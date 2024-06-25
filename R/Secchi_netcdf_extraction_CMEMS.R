# WARNING!!!####
# This seems to create very odd output values: NAs present in odd places.
# NAs ABSENT where they should be
# Possibly the lookup function finds the geographically closest value regardless of how close it is, ignoring input NAs, which we don't want.
# I then used QGis:
# Load netcdf as raster
# Toolbox, raster conversion, rearrange bands: select the 4 bands we want to keep
# (43099, 43189, 43280, 43372) from below
# edit: used 43281 for the 3rd/July/07 value since 43280 is mostly empty & 43281 is full of values.
# Creates new output, can ignore first file.
# Plugins: install point sampling tool. Then use that to bind raster band values to grids point values.

library(ncdf4)
library(pbapply) #progress bar apply
library(parallel) #cluster, detectCores
# library(doMC) #parallel loops, not used
library(stringr)
library(beepr)
library(data.table)
options(error = function() beep(9))  # give warning noise if it fails


mycores <- detectCores() - 1


#NetCDF subset extract save secchi####
setwd("/home/simon/Documents/Si Work/PostDoc Work/Kroetz & Dedman Sawfish BRT/Turbidity Secchi/")
secchi <- nc_open(filename = "dataset-oc-glo-opt-multi-l3-zsd_4km_daily-rep-v02_1625164014710.nc", verbose = T)
#Subset to extents
LonIdx <- which(secchi$dim$lon$vals < -80.3 & secchi$dim$lon$vals > -81.7) # don't need to spatial subset, already done in download
LatIdx <- which(secchi$dim$lat$vals < 26 & secchi$dim$lat$vals > 25)
# time = days since 1900-01-01. jan apr jul oct 15th 2018
library(lubridate)
datelist <- c("2018-01-01",
              "2018-04-01",
              "2018-07-01",
              "2018-10-01")
as.Date("2018-01-01") - as.Date("1900-01-01") # 43099
as.Date("2018-04-01") - as.Date("1900-01-01") # 43189
as.Date("2018-07-01") - as.Date("1900-01-01") # 43280
as.Date("2018-10-01") - as.Date("1900-01-01") # 43372
datedays <- c(43099, 43189, 43280, 43372)
TimeIdx <- which(secchi$dim$time$vals %in% datedays)
# see https://stackoverflow.com/questions/58631421/ncvar-get-cannot-allocate-vector-of-size-for-netcdf4-subset-no-matter-how-smal
lon <- secchi$dim$lon$vals[LonIdx]  # longitude array indexed by subset zone only
lat <- secchi$dim$lat$vals[LatIdx]   # latitude array

z <- ncvar_get(nc = secchi, #get Z data for those extents
               varid = secchi$var$ZSD,
               start = c(LonIdx[1],
                         LatIdx[1],
                         TimeIdx[1]),
               count = c(length(LonIdx),
                         length(LatIdx),
                         length(TimeIdx)),
               verbose = T)
rownames(z) <- as.character(lon)
colnames(z) <- as.character(lat)

# Z is 3 dimensional due to the 4 dates, so need to split out into 4 2D objects.
for (dateindex in 1:length(datelist)) {
  saveRDS(object = z[, , dateindex],
          file = paste0("z_", datelist[dateindex], ".Rds"))
}

saveRDS(object = lon, file = "/home/simon/Documents/Si Work/PostDoc Work/Kroetz & Dedman Sawfish BRT/Turbidity Secchi/lon.Rds")
saveRDS(object = lat, file = "/home/simon/Documents/Si Work/PostDoc Work/Kroetz & Dedman Sawfish BRT/Turbidity Secchi/lat.Rds")
# saveRDS(object = datedays, file = "/home/simon/Documents/Si Work/PostDoc Work/Kroetz & Dedman Sawfish BRT/Turbidity Secchi/datedays.Rds")


# library(tidyr) # pivot longer
# library(magrittr) # %<>%
# ztbl <- as_tibble(z, rownames = "lon")
# ztbl %<>% pivot_longer(-lon, names_to = "lat", values_to = "secchi") #don't know if I did this originally, but this makes it a 3 column df
# detach("package:tidyr", unload = TRUE) # else loads df_i as tibble which ruins things later
# detach("package:magrittr", unload = TRUE) # else loads df_i as tibble which ruins things later
# saveRDS(object = ztbl, file = "secchitbl.Rds")
# rm(list = c("z", "lat", "lon", "secchi", "LatIdx", "LonIdx"))
# nc_close(secchi) #close connection


# Do processing
{setwd("/home/simon/Documents/Si Work/PostDoc Work/Kroetz & Dedman Sawfish BRT/Turbidity Secchi/") #load basemap as chunk
  z_20180101 <- readRDS("z_2018-01-01.Rds")
  z_20180401 <- readRDS("z_2018-04-01.Rds")
  z_20180701 <- readRDS("z_2018-07-01.Rds")
  z_20181001 <- readRDS("z_2018-10-01.Rds")
  lon <- readRDS("lon.Rds")
  lat <- readRDS("lat.Rds")
  datedays <- readRDS("datedays.Rds")
  beep(1)} #notify z loaded

# secchi lookup function####
if (!all(c(exists("z"), exists("lat"), exists("lon"), exists("datedays")))) print("Need z matrix and lat & lon arrays loaded")
getz <- function(x) { # getz function for apply #x is the df
  lon_index <- which.min(abs(lon - x["lon"])) #index pos where bathy lon is closest to df_i$lon
  lat_index <- which.min(abs(lat - x["lat"]))
  # closest point lookup function means it'll append values to all expvars/resvars locations regardless of how far away the nearest secchi point location is
  # that location could have an NA value but if not, it could be 4km away... or worse?
  c(z_20180101[lon_index, lat_index], #z score for those 2 indices
    z_20180401[lon_index, lat_index], # c() returns a vector of 4 values
    z_20180701[lon_index, lat_index],
    z_20181001[lon_index, lat_index])
} # close getz function

setwd("/home/simon/Documents/Si Work/PostDoc Work/Kroetz & Dedman Sawfish BRT/DST/June 2020 code and files/Raster/5m/")
expvars <- read.csv(file = "ExpvarsDST5.csv")
resvars <- read.csv(file = "ResvarsDST5.csv")
grids <- read.csv(file = "GridsDST5.csv")
setwd("/home/simon/Documents/Si Work/PostDoc Work/Kroetz & Dedman Sawfish BRT/Turbidity Secchi/")
expvars[,c("Secchi_20180101",
           "Secchi_20180401",
           "Secchi_20180701",
           "Secchi_20181001")] <- pbapply(expvars[,c("lon","lat")], #only nonNA rows, only lat lon cols input
                                          1, # per row of i
                                          getz, # apply function, checking that i row's value for lat & lon against all values in lat & lon objects
                                          cl = mycores) #on rows, run function
resvars[,c("Secchi_20180101",
           "Secchi_20180401",
           "Secchi_20180701",
           "Secchi_20181001")] <- pbapply(resvars[,c("lon","lat")], #only nonNA rows, only lat lon cols input
                                          1, # per row of i
                                          getz, # apply function, checking that i row's value for lat & lon against all values in lat & lon objects
                                          cl = mycores) #on rows, run function
grids[,c("Secchi_20180101",
         "Secchi_20180401",
         "Secchi_20180701",
         "Secchi_20181001")] <- pbapply(grids[,c("lon","lat")], #only nonNA rows, only lat lon cols input
                                        1, # per row of i
                                        getz, # apply function, checking that i row's value for lat & lon against all values in lat & lon objects
                                        cl = mycores) #on rows, run function
write.csv(x = expvars, file = "Expvars.csv", row.names = FALSE)
write.csv(x = resvars, file = "Resvars.csv", row.names = FALSE)
write.csv(x = grids, file = "Grids.csv", row.names = FALSE)
