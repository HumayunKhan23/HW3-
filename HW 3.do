capture log close
log using "640 HW #2.txt", text replace

* ECON 640 – HW3 Q2 — Part (a) single sample

clear all
set more off
set seed 1

* ---- params ----
local G   50
local T   10
local rho 0.5
local alpha 0
local beta  1

* ---- panel skeleton ----
set obs `G'
gen id = _n
expand `T'
bys id: gen t = _n
xtset id t
sort id t

* ---- cluster heteroskedasticity: sigma_i ~ U[0.5,2] ----
bys id: gen sigma_i = runiform(0.5, 2)
bys id: replace sigma_i = sigma_i[1]

* ---- shocks, AR(1) errors (loop-free) ----
gen eps = rnormal()
by id (t): gen u = .
by id (t): replace u = sigma_i*eps if _n==1
by id (t): replace u = `rho'*u[_n-1] + sigma_i*eps if _n>1

* ---- regressor and outcome ----
gen x = rnormal()
gen y = `alpha' + `beta'*x + u

* ---- estimates ----
reg y x
di as txt "OLS:   b=" %6.3f _b[x] "  SE(usual)=" %6.3f _se[x]

reg y x, vce(cluster id)
di as txt "C-OLS: b=" %6.3f _b[x] "  SE(cluster)=" %6.3f _se[x]

xtgls y x, panels(hetero) corr(ar1)
di as txt "GLS:   b=" %6.3f _b[x] "  SE(GLS)=" %6.3f _se[x]

*Using one simulated panel (G=50, T=10, ρ=0.5), OLS and clustered OLS deliver similar point estimates near the true β=1, but the clustered SE is appropriately larger than the conventional OLS SE due to within-cluster correlation and heteroskedasticity. GLS/FGLS, which models an AR(1) within panels with panel-level heteroskedasticity, yields a slightly different β̂ (0.908) and the smallest SE (0.044), reflecting efficiency gains when the maintained error structure is correct. Overall, inference based on clustered SEs is more conservative than OLS, and GLS/FGLS is most efficient under the DGP.



* Q2(b) Monte Carlo
clear all
set more off
set seed 987654

cap mkdir "results"

cap program drop one_rep
program define one_rep, rclass
    version 16.1
    * Positional order: G T rho alpha beta
    args G T Rho A B
    local G   = real("`G'")
    local T   = real("`T'")
    local Rho = real("`Rho'")
    local A   = real("`A'")
    local B   = real("`B'")

    clear
    set obs `G'
    gen id = _n
    expand `T'
    bysort id: gen t = _n
    xtset id t
    sort id t

    * sigma_i ~ U[0.5,2] (cluster hetero)
    bysort id: gen sigma_i = runiform(0.5, 2)
    bysort id: replace sigma_i = sigma_i[1]

    * AR(1) errors (loop-free)
    gen eps = rnormal()
    by id (t): gen u = .
    by id (t): replace u = sigma_i*eps if _n==1
    by id (t): replace u = `Rho'*u[_n-1] + sigma_i*eps if _n>1

    * regressor & outcome
    gen x = rnormal()
    gen y = `A' + `B'*x + u

    * OLS (usual SE)
    quietly reg y x
    return scalar b_ols  = _b[x]
    return scalar se_ols = _se[x]

    * OLS with clustered SEs
    quietly reg y x, vce(cluster id)
    return scalar se_clu = _se[x]

    * GLS/FGLS
    capture noisily xtgls y x, panels(hetero) corr(ar1)
    if (_rc==0) {
        return scalar b_gls  = _b[x]
        return scalar se_gls = _se[x]
    }
    else {
        return scalar b_gls  = .
        return scalar se_gls = .
    }
end

* Smoke test: ONE replication
one_rep 50 10 0.5 0 1
return list

* Monte Carlo: 1000 reps
simulate ///
    b_ols=r(b_ols) se_ols=r(se_ols) ///
    se_clu=r(se_clu) b_gls=r(b_gls) se_gls=r(se_gls), ///
    reps(1000) nodots: ///
    one_rep 50 10 0.5 0 1

* Save draws and make plots/summary
tempfile sim
save `sim', replace
export delimited using "results/partB_sim_draws.csv", replace

use `sim', clear
gen bias_ols = b_ols - 1
gen bias_gls = b_gls - 1

preserve
collapse (mean) mean_b_ols=b_ols mean_b_gls=b_gls ///
                 mean_bias_ols=bias_ols mean_bias_gls=bias_gls ///
                 mean_se_ols=se_ols mean_se_clu=se_clu mean_se_gls=se_gls
export delimited using "results/partB_summary_means.csv", replace
restore

histogram b_ols, normal width(0.02) ///
    title("β̂ distribution: OLS") xtitle("β̂") xline(1, lpattern(dash))
graph export "results/hist_beta_ols.png", replace width(1600)

histogram b_gls if !missing(b_gls), normal width(0.02) ///
    title("β̂ distribution: GLS/FGLS") xtitle("β̂") xline(1, lpattern(dash))
graph export "results/hist_beta_gls.png", replace width(1600)

twoway (kdensity b_ols) (kdensity b_gls if !missing(b_gls)), ///
    legend(order(1 "OLS" 2 "GLS/FGLS")) ///
    title("Kernel densities of β̂") xtitle("β̂")
graph export "results/kdensity_beta_ols_vs_gls.png", replace width(1600)

di as txt "Saved: results/partB_sim_draws.csv, partB_summary_means.csv, and figures."

log close
