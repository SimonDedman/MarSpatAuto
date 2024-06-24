# With DO2 from World Ocean Atlas, downloaded by month, row appended, month column addded
# append to existing data by lat+lon+depth+time
# Simon Dedman 2019.05.09
library(R.utils)
library(stringr)
library(tidyverse)
library(lubridate) # month(), others?
library(dplyr)
library(magrittr)
library(parallel) #makeCluster
library(snow) # parSapply
library(beepr)

#COMPILE AS FUNCTION FAILS####
#L69 & 101 depthbins not exported/found in function. Need to specify environment?
# clusterExport(envir) argument. No longer global envir in function?
loadlistcompare = TRUE

machine <- "/home/simon/Documents/Si Work/" #Nautilus/Aquarius
# machine <- "/media/Seagate/Work/" #Poseidon
loadloc = paste0(machine, "Blocklab/abft_diving/6_GL_ILD_append/") #ensure trailing /slash
saveloc = paste0(machine, "Blocklab/abft_diving/7_DO2_append/") #ensure trailing /slash
whichfiles <- ".Rds" # "5112003_L231-0194_L_D" #

mycores <- 8 #Nautilus
# mycores <- 12 #Aquarius
# mycores <- 16 #Poseidon
# mycores <- detectCores() - 1

# download unzip add_month create_df for 12 months do2####
# setwd(paste0(machine, "Blocklab/MapData/Oxygen/"))
# o2colnames <- c("Latitude", "Longitude", as.character(seq(from = 0, to = 100, by = 5)), as.character(seq(from = 125, to = 500, by = 25)), as.character(seq(from = 550, to = 1500, by = 50)))
# for (o in sprintf("%02d", 1:12)) { #2 digit with leading 0: 1 to 01 etc
#   download.file(paste0("https://data.nodc.noaa.gov/woa/WOA18/DATA/oxygen/csv/all/1.00/woa18_all_o", o, "an01.csv.gz"), destfile = paste0("O2_", o, ".csv.gz")) #download files
#   gunzip(paste0("O2_", o, ".csv.gz"), overwrite = TRUE) #unzip em, deletes zip file after, overwrites existing same-named csvs
#
#   assign(paste0("O2_", o), # assign to name e.g. O2_01
#          data.frame(Month = rep(as.numeric(o), 41088), # a df with 1st column as month
#                     read_csv(paste0("O2_", o, ".csv"), # other cols as read in unzipped csv
#                              skip = 2, # skip 1st 2 rows of csv
#                              col_names = o2colnames))) # give it proper colnames
#
#   if (which(sprintf("%02d", 1:12) == o) == 1) { # if this is the first file
#     do2 <- get(paste0("O2_", o)) } else { # make do2 object which is frst file, else
#       do2 <- rbind(do2, #make do2 an rbind of existing do2
#                    get(paste0("O2_", o))) #and current file
#     } # close if else
#
#   rm(list = paste0("O2_", o)) # remove current file fter being added to do2
#   print(paste0("done ", which(sprintf("%02d", 1:12) == o), " of 12"))
#
#   if (which(sprintf("%02d", 1:12) == o) == 12) { #if last loop
#     colnames(do2) <- c("Month", o2colnames) #fix colnams
#     rm(o) # remove o
#     rm(o2colnames) # rewmove o2colnames
#     write.csv(x = do2, file = "do2.csv", row.names = F)
#     } #close final if
# } # close o

# load & XY subset do2####
# do2 <- read_csv(paste0(machine, "Blocklab/MapData/Oxygen/woa18_o2atDep_12mos_StatMean.csv"))
# do2 <- read_csv("do2.csv")
# do2 <- filter(do2, between(Latitude, 8, 65), between(Longitude, -98, 36)) # subset by NAtl area to speed up search space? data are -98W:36E & 8N:65N
# saveRDS(object = do2, file = "do2_NAtl.Rds")
do2 <- readRDS(paste0(machine, "Blocklab/MapData/Oxygen/do2_NAtl.Rds"))
do2 %<>% pivot_longer(cols = colnames(do2)[4:length(colnames(do2))], #convert to long format
                      names_to = "depbin",
                      values_to = "DO2")
do2$depbin <- as.numeric(do2$depbin) #colname characters to numeric
depthbins <- sort(unique(do2$depbin)) #create ascending vec of unique values for bins

# loop through track files adding do2####
setwd(loadloc)
loadlist <- list.files(pattern = whichfiles) #list files based on specified pattern above

#loadlist comparison chunk####
if (loadlistcompare) {
  setwd(saveloc)
  savelist <- list.files(pattern = whichfiles) #list files based on specified pattern above
  print("in loadlist but not savelist, not processed?")
  print(loadlist[which(!loadlist %in% savelist)])
  loadlist <- loadlist[which(!loadlist %in% savelist)] # update loadlist for rerun
  setwd(loadloc)}

for (i in loadlist) { #sequential # i <- loadlist[1]
  df_i <- readRDS(i) #assign file to name, prepend with x to avoid numerical named object
  print(paste0(which(loadlist == i), " of ", length(loadlist), "; adding DO2 data to ", i))
  df_i$Month <- month(df_i$DateTimeUTCmin5) #create month to join to do2
  # latlons are 1 degree on the 0.5s. bin df_i latons to this then index by those new columns
  df_i$latbin <- rep(NA, nrow(df_i)) #create blank container vec
  matchlat <- findInterval(df_i$lat, sort(unique(do2$Latitude))) #returns vector of indices in sort(unique(do2$Latitude))
  df_i$latbin <- sort(unique(do2$Latitude))[matchlat] #returns the do2 latitude values at those indices
  df_i$lonbin <- rep(NA, nrow(df_i))
  matchlon <- findInterval(df_i$lon, sort(unique(do2$Longitude)))
  df_i$lonbin <- sort(unique(do2$Longitude))[matchlon]
  rm(list = c("matchlat", "matchlon")) #remove objects

  # Precalculate closest bin for each row, thanks to Marius
  # https://stackoverflow.com/questions/56178417/r-fast-parallel-multicolumn-multirow-lookup
  # df_i$depbin = sapply(df_i$Depth.m., function(d) depthbins[which.min(abs(depthbins - d))])

  cl <- makeCluster(mycores) #FORK won't work in windows. But doesn't work in linux either! , type = "FORK" : unknown cluster type
  clusterExport(cl, "depthbins")
  df_i$depbin <- rep(NA, nrow(df_i)) #NAs corresponding to any NA Depth.m. values
  #For nonNA depths rows only, assign to depbin column, via parallel apply sent to cl clusters,
  # A function applied on d which is nonNA depths, that calcs the abs dist of each depth from the depthbins vector
  # And returns the value at that position in depthbins i.e. the bin value nearest the depth
  df_i[which(!is.na(df_i$Depth.m.)), "depbin"] <- parSapply(cl, df_i$Depth.m.[which(!is.na(df_i$Depth.m.))], function(d) depthbins[which.min(abs(depthbins - d))])
  stopCluster(cl)

  df_i %<>% left_join(do2, by = c("Month" = "Month", # merge dfs, keep df_i, add do2 vals
                                  "latbin" = "Latitude",
                                  "lonbin" = "Longitude",
                                  "depbin" = "depbin")) %>%
    dplyr::select(-Month, -latbin, -lonbin, -depbin) # delete columns
  df_i <- df_i[order(df_i[,"Index"]),] #reorder by index
  saveRDS(object = df_i, file = paste0(saveloc,i))

  #Cleanup section####
  rm(list = c("df_i")) #remove loop objects
  gc() #garbage collection, free up memory
} #close i loop
rm(list = ls()) #remove all objects
beep(8) #notify completion
invisible(lapply(paste0('package:', names(sessionInfo()$otherPkgs)), detach, character.only = TRUE, unload = TRUE)) #unload detach all packages
gc() #garbage collection, free up memory
# } # close function
