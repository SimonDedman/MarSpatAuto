# Von Bertalanffy Growth Function with NAs allowed
# Simon Dedman 2019.09.13
# use vonB in reverse to convert age to length per day
# VonBertalanffy parameters, Restrepo et al 2010:
# Linf (cm): 314.9
# k: 0.089
# t0 (year): -1.13
# variance Linf: 19.43 (not reqd?)
# have age from length, want length from age
# if age is missing, populate with NA instead of crashing
VBGFna <- function(x) { #takes age and returns length cm, or NA
  library(TropFishR) #VGBF
  if (is.na(x)) { #required as VBGF crashes on NAs
    return(NA) #this allow columns with NAs to be used
  } else { #but have to do as an apply function
    return(VBGF(param = list(Linf = 314.9, #have requested na.rm addition to VBGF
                             K = 0.089, #see tropfishr github page, tobias / tokami
                             t0 = -1.13),
                t = x))
  }} #close else/function

# DayStats$DailyMaxFishLengthCm <- rep(NA, nrow(DayStats)) #create blank column
# # convert age to length, max of each day
# DayStats$DailyMaxFishLengthCm <- apply(DayStats[,"DailyMaxAge"], 1, VBGFna) #data, margin 1=rows, function
