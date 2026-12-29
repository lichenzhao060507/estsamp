*! estsamp 1.0.0 certification. Run in a fresh session. Clears data and estimates.
version 16.0
clear all
set more off
set linesize 150
local old `c(varabbrev)'
foreach setting in off on {
    set varabbrev `setting'
    di "C1 nlsw88 | varabbrev `setting'"
sysuse nlsw88
gen double lnwage=ln(wage)
quietly regress lnwage grade ttl_exp i.occupation
estimates store m1
quietly regress lnwage grade ttl_exp i.industry
estimates store m2
quietly regress lnwage grade ttl_exp i.occupation i.industry union
estimates store m3
estsamp m1 m2 m3, common(in_all) cause balance(lnwage grade ttl_exp) pairs(all)
return list


assert r(K)==3 & r(N_all)==2246 & r(N_common)==1859 & r(N_union)==2239
assert reldif(r(share_common),100*1859/2239)<1e-12
assert "`r(models)'"=="m1 m2 m3" & "`r(common_var)'"=="in_all"
assert "`r(mode)'"=="estimates"
matrix S=r(summary)
matrix T=r(transitions)
matrix C=r(common)
matrix U=r(turnover)
matrix J=r(jaccard)
matrix H=r(causes)
matrix B=r(balance)
assert S[1,1]==2235 & S[2,1]==2230 & S[3,1]==1859
assert T[1,3]==-5 & T[1,4]==9 & T[1,5]==4 & T[2,4]==371 & T[2,5]==0
assert rowsof(B)==9 & abs(B[1,7]-.30533)<.00001
assert reldif(B[1,6],-.39325)<.00001
assert in_all==!missing(lnwage,grade,ttl_exp,occupation,industry,union)
local text : label (in_all) 1
assert "`text'"=="Common"
forvalues i=1/3 {
    quietly estimates restore m`i'
    gen byte s`i'=e(sample)
}
forvalues i=1/3 {
    forvalues j=1/3 {
        quietly count if s`i' & s`j'
        assert C[`i',`j']==r(N)
        quietly count if s`i'!=s`j'
        assert U[`i',`j']==r(N)
        quietly count if s`i' | s`j'
        assert reldif(J[`i',`j'],100*C[`i',`j']/r(N))<1e-12
    }
}
forvalues k=1/4 {
    assert H[`k',1]==T[ceil(`k'/2),5-mod(`k',2)]
    assert H[`k',1]==H[`k',2]+H[`k',5]
    assert H[`k',2]==H[`k',3]+H[`k',4]
    assert H[`k',5]==H[`k',6]+H[`k',7]
    assert H[`k',1]==H[`k',3]
}
di "C4 active estimates, signatures and changed data"
quietly regress wage grade
scalar saved_b=_b[grade]
datasignature
local before `r(datasignature)'
quietly estsamp m1 m2 m3, cause balance(grade)
assert "`e(cmd)'"=="regress" & _b[grade]==saved_b
datasignature
di "before `before' after `r(datasignature)'"
assert "`before'"=="`r(datasignature)'"
capture noisily estsamp m1 absent
assert _rc==111
assert _b[grade]==saved_b
quietly datasignature
assert "`before'"=="`r(datasignature)'"
capture noisily estsamp m1
assert _rc==198
capture noisily estsamp m1 m2 m3, generate(nope)
assert _rc==198
gen int wt=1+mod(_n,3)
quietly regress wage grade [fw=wt]
estimates store fw
quietly estsamp fw m1, cause
assert r(n_1)==2244
replace wt=wt+1 in 1
capture noisily estsamp fw m1
assert _rc==459
quietly regress wage grade
assert s1[1]==1
drop in 1
capture noisily estsamp m1 m2
assert _rc==459
di "C4 drop in 1 returned 459"
assert _b[grade]==saved_b
estimates clear
di "C2 panel, time operators and clustered inference"
clear
set obs 48
gen id=ceil(_n/4)
bysort id: gen t=_n
xtset id t
gen double x=sin(_n)
gen double y=cos(_n)+x/3+t/10
gen double z=mod(_n,7)
replace z=. if id==1 & t<=3
replace z=. if id==2 & t==2
gen byte region=ceil(id/2)
quietly regress y x
estimates store base
quietly xtreg y L.x, fe
estimates store lag
estsamp base lag, panel(id) cause balance(x) cluster(region) detail
assert r(only_1)==12 & r(N_id_common)==12 & r(N_id_all)==12
assert r(causes)[1,3]==12 & r(causes)[1,5]==0
assert r(summary)[2,2]==12 & r(transitions)[1,11]==12
scalar pc=r(balance)[1,7]
gen byte start=t==1
quietly regress x start, vce(cluster region)
assert reldif(pc,2*ttail(e(df_r),abs(_b[start]/_se[start])))<1e-10
capture which reghdfe
if !_rc {
    which reghdfe
    quietly reghdfe y x z, absorb(id)
    assert e(num_singletons)==1
    estimates store hd
    estsamp base hd, panel(id) cause balance(x)
    assert r(only_1)==5 & r(N_id_common)==11
    assert r(causes)[1,3]==4 & r(causes)[1,6]==1 & r(causes)[1,7]==0
    assert r(transitions)[1,9]==1 & r(transitions)[1,10]==0
    assert "`r(clustervar)'"=="id" & r(balance)[1,7]<.
}
else di "Optional reghdfe unavailable"

gen double w=z
replace w=1 if id==1
quietly areg y x z w if id!=3, absorb(id)
estimates store ar
quietly estsamp base ar, cause
assert r(causes)[1,3]==3 & r(causes)[1,4]==1 & r(causes)[1,7]==4
quietly regress y i.id##c.z D.x F.x
estimates store ts
quietly estsamp base ts, cause
assert r(causes)[1,4]==1 & r(causes)[1,2]==27
estimates clear
ereturn clear
di "C3 flags and boundary conditions"
clear
set obs 8
gen a=mod(_n-1,2)
gen b=mod(floor((_n-1)/2),2)
gen constant=1
gen id=ceil(_n/2)
label define cat 0 "keep"
quietly estsamp in 1/4, flags(a b) common(allin) generate(cat) balance(constant)
assert r(K)==2 & r(N_all)==4 & r(N_union)==3 & r(N_common)==1
assert r(n_1)==2 & r(n_2)==2 & r(only_1)==1 & r(only_2)==1
assert r(both)==1 & r(neither)==1 & r(net_diff)==0 & r(diff_total)==2
assert reldif(r(jaccard_pct),100/3)<1e-12 & missing(r(balance)[1,7])
assert "`r(mode)'"=="flags" & "`e(cmd)'"==""
assert cat==_n-1 & allin==(_n==4) in 1/4
assert missing(cat) & missing(allin) in 5/8
local text : label (cat) 3
assert "`text'"=="Both"
local text : label cat 0
assert "`text'"=="keep"
capture noisily estsamp, flags(a b) generate(cat)
assert _rc==110
capture noisily estsamp, flags(a b) common(allin)
assert _rc==110
capture noisily estsamp if 0, flags(a b)
assert _rc==2000
capture noisily estsamp, flags(a)
assert _rc==198
capture noisily estsamp
assert _rc==198
capture noisily estsamp m1 m2, flags(a b)
assert _rc==198
capture noisily estsamp, flags(a b) cause
assert _rc==198
replace a=. in 1
capture noisily estsamp, flags(a b)
assert _rc==459
di "C3 missing flag returned 459"
quietly estsamp if _n>1, flags(a b)
assert r(N_all)==7
replace a=2 in 1
capture noisily estsamp, flags(a b)
assert _rc==459
di "C3 nonbinary flag returned 459"
replace a=mod(_n,2)
replace b=1-a
quietly estsamp, fl(a b) pan(id) pa(all)
assert r(N_id_common)==4 & r(N_common)==0 & r(transitions)[1,11]==4
replace a=0
replace b=0
quietly estsamp, flags(a b) balance(constant)
assert r(N_union)==0 & missing(r(jaccard_pct)) & missing(r(share_common))
clear
di "C1-C4 PASS varabbrev `setting'"
}
set varabbrev `old'
di "ESTSAMP CERTIFICATION COMPLETE"
