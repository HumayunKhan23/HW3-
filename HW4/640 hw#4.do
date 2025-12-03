clear all
set more off
log close
log using "hw4_log.txt", replace

*Part A

sysuse auto, clear

* OLS
quietly reg price weight mpg
eststo ols

estat hettest 

/*

chi-squared =  14.78
Prob > chi-squared = 0.0001

We can reject the null hypothesis and assume heteroskedasticity.

*/



* OLS white
quietly reg price weight mpg, robust

eststo white

esttab ols white, se drop(_cons) b(%9.3f) mtitles("OLS" "White")

	

/*

                      OLS           White   
--------------------------------------------
weight              1.747***        1.747** 
                  (0.641)         (0.778)   

mpg               -49.512         -49.512   
                 (86.156)        (95.807)   
--------------------------------------------


Robust (White) standard errors usually end up bigger than 
the regular OLS ones because they don’t assume constant 
variance in the errors. Instead of using the simple 
sigma² (X'X)^−1 formula, the robust version puts in a 
matrix made from the squared residuals.

Since Ω isn’t just the identity matrix, the math doesn’t 
cancel out the same way as OLS, and we’re left with a bigger 
estimated variance. That’s why the robust SEs tend to come 
out larger.

*/
	
**** Part B ****
sysuse nlsw88, clear

* OLS
quietly regress wage age collgrad if !missing(occupation)
eststo ols

* Cluster-robust
quietly regress wage age collgrad, cluster(occupation)
eststo cluster

esttab ols cluster, se drop(_cons) b(%9.3f) mtitles("OLS" "Cluster")


/*

				      OLS         Cluster   
--------------------------------------------
age                -0.067*         -0.067   
                  (0.038)         (0.043)   

collgrad            3.633***        3.633***
                  (0.276)         (0.675)   
--------------------------------------------

The cluster-robust standard errors are bigger because clustering 
lets people in the same occupation share similar shocks. OLS acts 
like everyone’s completely independent, which isn’t realistic 
people with the same job can easily have similar wage-related 
factors that the model doesn’t capture.

So when we cluster by occupation, there is a separate variance 
piece for each occupation using the OLS residuals. Once you let the 
errors be correlated within groups, the standard errors naturally 
go up. 

Also, we drop the missing occupation values so both regressions are 
actually using the same people, otherwise the coefficients wouldn’t 
line up.

*/

**** Part C ****
bcuse cps91, clear

* linear-log
gen lnexper = ln(exper)
quietly reg hrwage lnexper
eststo linlog

*linear
quietly reg hrwage exper
eststo linear

esttab linear linlog, se drop(_cons) b(%9.3f)

/*

                         
                   hrwage          hrwage   
--------------------------------------------
exper              -0.018                   
                  (0.012)                   

lnexper                             0.046   
                                  (0.189)   
--------------------------------------------
N                    3286            3276   
--------------------------------------------

In the linear model, experience has a small, 
negative and not very precise effect on wages. When we log 
experience, the interpretation changes (it becomes an 
elasticity), but the coefficient is still not 
significant.

Neither version shows a clear or strong link 
between experience and wages in this dataset.


*/


**** Part D ****
bcuse bwght2, clear
quietly logit lbw cigs mage
eststo logit
quietly margins, dydx(cigs) post
eststo  margcigs

quietly logit lbw cigs mage
quietly margins, dydx(mage) post
eststo margmage

esttab logit margcigs margmage, se drop(_cons) b(%9.3f) ///
    mtitles("Logit" "M.E." "M.E.")

/*
------------------------------------------------------------
                      (1)             (2)             (3)   
                    Logit           M.E.              M.E   
------------------------------------------------------------
main                                                        
cigs                0.042           0.001                   
                  (0.032)         (0.000)                   

mage               -0.067                          -0.001   
                  (0.042)                         (0.001)   
------------------------------------------------------------
N                    1722            1722            1722   
------------------------------------------------------------

The logit coefficients are in log odds so the marginal effects give 
better interpretation. The marginal effect for cigarettes (0.001) 
means that smoking one more cigarette per day increases the probability 
of low birth weight by about 0.1 percentage points. For maternal age, 
the marginal effect (–0.001) suggests that each additional year slightly 
reduces this probability by about 0.1 percentage points. Both effects 
are small and not statistically strong.

*/
log close