# DST code in R, DistToShoreAppend.R####
library(sf) # sudo apt install libudunits2-dev
library(raster)
library(maptools)
library(tiff)
library(tidyverse)
library(viridis)
library(rasterVis)


# setwd("/home/simon/Documents/Si Work/PostDoc Work/Kroetz & Dedman Sawfish BRT/DST/")
# setwd("~/R/PristisBRTanalysis/Kroetz & Dedman Analysis/Everglades mask for sawfish project_updated")
# setwd("/home/simon/Documents/Si Work/PostDoc Work/Kroetz & Dedman Sawfish BRT/DST/June 2020 code and files/")
setwd("/home/simon/Documents/Si Work/PostDoc Work/Kroetz & Dedman Sawfish BRT/")
# expvars = read.csv("/home/simon/Documents/Si Work/PostDoc Work/Kroetz & Dedman Sawfish BRT/SpatJoinExpvars/SSTSSS01Dep.csv")
# expvars <- read.csv("SSTSSS01Dep.csv")
# grids <- read.csv(paste0("../../SpatJoinExpvars/LatLonDepSstDstSss01.csv")) # for (i in c("01", "04", "07", "10")) # just copy the column to the other sheets
samples <- read.csv("./AndreaData2023-07-31_data-thru-2019.csv")
grids <- read.csv(paste0("./SpatJoinExpvars/Grids01.csv"))

# resvars <- read.csv("../../AndreaData2020.01.10.csv")
# resvars <- read.csv("2022-10-24_extra90.csv") # 2022-10-24 additional only
# colnames(resvars)[which(colnames(resvars) == "Longitude")] <- "lon" # replace/clean/rename colnames by name not number reference
# colnames(resvars)[which(colnames(resvars) == "Latitude")] <- "lat" # replace/clean/rename colnames by name not number reference
# should be independent of expvars / resvars, just does dst for any points

# Create a raster template for rasterizing the polys. Set grid resolution with res (degrees)
# r <- raster(xmn = min(expvars$lon, na.rm = T),
# xmx = max(expvars$lon, na.rm = T),
# ymn = min(expvars$lat, na.rm = T),
# ymx = max(expvars$lat, na.rm = T),
# res = 0.1) #0.1deg = 49.5mb
# class(r)
# data(wrld_simpl) # maptools

# Or rasterise vector in Qgis: raster, conversion, rasterise. Pixels, n x n rows columns, start at 100x100 and work up, I did 50,000 which was good. But would be >10gb. 10,000 was fine.
# first on coastline polygon: edit pencil, open attributes, select water_land = 0, delete selected features, save, leaving only 1, land. Then rasterize.
# see also: https://gis.stackexchange.com/questions/379768/qgis-3-16-rasterize-doesnt-show-anything change burn in to 128

# R <- ("./Raster/5m/raster5.tif")
# R <- ("/home/simon/Documents/Si Work/PostDoc Work/Kroetz & Dedman Sawfish BRT/Mapping/GIS shapefiles, rasters, etc/Everglades mask for sawfish project/July2020_updated_rasters/cliprast5.tif") # previous, missing islands sandbars etc
R <- ("/home/simon/Documents/Si Work/PostDoc Work/Kroetz & Dedman Sawfish BRT/Mapping/GIS shapefiles, rasters, etc/New Water_Land Mask/0.0004deg-res_Everglades_water_land7.tif") # 2023-08-30 new full coverage 0.00004*0.00004 degree res
# print(R)
# class(R)
fivem <- raster(R)
print(fivem)
# class      : RasterLayer
# dimensions : 26948, 28926, 779497848  (nrow, ncol, ncell)
# resolution : 5, 5  (x, y)
# extent     : 422770.6, 567400.6, 2738383, 2873123  (xmin, xmax, ymin, ymax)
# crs        : +proj=utm +zone=17 +datum=NAD83 +units=m +no_defs
# source     : /home/simon/Documents/Si Work/PostDoc Work/Kroetz & Dedman Sawfish BRT/Mapping/GIS shapefiles, rasters, etc/Everglades mask for sawfish project/July2020_updated_rasters/cliprast5.tif
# names      : cliprast5
# values     : 0, 1  (min, max)
crs(fivem) <- "+proj=utm +zone=17 +datum=NAD83 +units=m +no_defs" # set CRS for fivem if absent

# class      : RasterLayer
# dimensions : 38354, 47450, 1819897300  (nrow, ncol, ncell)
# resolution : 4e-05, 4e-05  (x, y)
# extent     : -82.16559, -80.26759, 24.51758, 26.05174  (xmin, xmax, ymin, ymax)
# crs        : +proj=longlat +datum=WGS84 +no_defs
# source     : 0.0004deg-res_Everglades_water_land7.tif
# names      : X0.0004deg.res_Everglades_water_land7

# Need to convert from latlon to projected, or do as metres in QGis
# Already has crs, so just transform? See if it works without first??



plot(fivem)
# rr <- ("./Raster/25m/raster25.tif")
# quarterm <- raster(rr)
# print(quarterm)
#
# rrr <- ("./Raster/100m/glades_raster_100.tif")
# hundredm <- raster(rrr)
# print(hundredm)


# raster griddistance approach####
d <- gridDistance(fivem, origin = 1)
# 2020.06.25 21:08
# 2020.07.07 cliprast5.ovr 21:20 -  21:45 but nothing produced?!
# 2020.07.08 cliprast5.tif 08:40 - unknown before 11:30

plot(d)

writeRaster(d, filename = "./Raster/5m/raster5diffCalc", format = "GTiff", overwrite = T) # save object was/is 2.2gb
# d <- ("/home/simon/Documents/Si Work/PostDoc Work/Kroetz & Dedman Sawfish BRT/DST/June 2020 code and files/Raster/5m/raster5diffCalc.tif")
# d <- raster(d)
expvars$DistanceToShoreKm <- rep(NA, nrow(expvars)) # create blank container vec
resvars$DistanceToShoreKm <- rep(NA, nrow(resvars)) # create blank container vec
# compare distances calc####
# https://gis.stackexchange.com/questions/279079/extracting-value-of-raster-with-coordinates-using-r
expvarssp <- SpatialPoints(expvars[, c("lon", "lat")])
# colnames(resvars)[which(colnames(resvars) == "MidpointLat")] <- "lat"
# colnames(resvars)[which(colnames(resvars) == "MidpointLon")] <- "lon"
resvarssp <- SpatialPoints(resvars[, c("lon", "lat")])

# raster is in crs:+proj=utm +zone=17 +datum=NAD83 +units=m +no_defs
# need to convert the spatialpoints to the same.
print(resvarssp) # crs:NA # first need to set the CRS to WGS84? Latlon
crs(resvarssp) <- "+proj=longlat +datum=WGS84 +no_defs +ellps=WGS84 +towgs84=0,0,0" # set CRS for existing projection
resvarsspNAD <- spTransform(resvarssp, crs(fivem)) # convert to raster's projection
crs(expvarssp) <- "+proj=longlat +datum=WGS84 +no_defs +ellps=WGS84 +towgs84=0,0,0" #
expvarsspNAD <- spTransform(expvarssp, crs(fivem))

# check spatial points fall within raster extent
# extent(resvarsspNAD)
# extent(d)

# extract raster distance values at the point locations
DSTexpvarssp <- raster::extract(d, expvarsspNAD, sp = T) # tidyverse_conflicts() ✖ tidyr::extract() masks raster::extract()
DSTresvarssp <- raster::extract(d, resvarsspNAD, sp = T) # tidyverse_conflicts() ✖ tidyr::extract() masks raster::extract()

DSTexpvarsspLL <- spTransform(DSTexpvarssp, crs(expvarssp)) # convert from raster projection to original latlon
DSTresvarsspLL <- spTransform(DSTresvarssp, crs(resvarssp)) # convert from raster projection to original latlon

expvars[, "DistanceToShoreKm"] <- (DSTexpvarsspLL@data) / 1000 # convert to Km from m
resvars[, "DistanceToShoreKm"] <- (DSTresvarsspLL@data) / 1000

write.csv(x = expvars, file = "./Raster/5m/ExpvarsDST5.csv", row.names = FALSE)
# write.csv(x = expvars, file = "Dep4pmSBS4pmSBT4pmDST.csv", row.names = FALSE)
write.csv(x = resvars, file = "./Raster/5m/ResvarsDST5.csv", row.names = FALSE)
# expvarsnonadst <- expvars[which(!is.na(expvars$DistanceToShoreKm)),] #QGis can't work with columns containing NA
# write.csv(x = expvarsnonadst, file = "ExpVarsJoinedQGisEEZdstNONA.csv", row.names = FALSE)


# website help for large rasters June 2020 ####
# levelplot(fivem,
#   col.regions = viridis,
#   xlab = NULL, ylab = NULL,
#   scales = list(draw = FALSE),
#   names.attr = paste("Band", seq_len(nlayers(fivem))),
#   maxpixels = 1e6
# )
# # raster looks correct for TTI and ENP/FL Bay
# n_values <- ncell(fivem) * nlayers(fivem)
# # memory in mb
# mem_est <- 8 * n_values / 2^20
# mem_act <- as.integer(object.size(readAll(fivem))) / 2^20
#
# mem_est # 6352.444
# mem_act # NA
#
# r_mean <- calc(fivem, mean, na.rm = TRUE) # Error in fun(v, na.rm = na.rm) : 'x' must be an array of at least two dimensions
# canProcessInMemory(fivem, verbose = TRUE)
# # 10.21 of free memory, need 24.81 gb


# Distance from Mangrove 2021-04####
M <- ("/home/simon/Documents/Si Work/PostDoc Work/Kroetz & Dedman Sawfish BRT/Mapping/GIS shapefiles, rasters, etc/2021_Mangroves_Florida/Mangrove_Habitat_In_Florida.tif")
# class      : RasterLayer
# dimensions : 10001, 10000, 100010000  (nrow, ncol, ncell)
# resolution : 0.0001554, 0.0001329467  (x, y)
# extent     : -81.7918, -80.2378, 24.6712, 26.0008  (xmin, xmax, ymin, ymax)
# crs        : +proj=utm +zone=17 +datum=NAD83 +units=m +no_defs
# source     : /home/simon/Documents/Si Work/PostDoc Work/Kroetz & Dedman Sawfish BRT/Mapping/GIS shapefiles, rasters, etc/2021_Mangroves_Florida/Mangrove_Habitat_In_Florida.tif
# names      : Mangrove_Habitat_In_Florida
## For ref: raster creation in QGis is shit and the output is 0:0 not 0:1. In R that seems to be Inf:-Inf i.e. -Inf is MAX. That values (expected to be 1) look like 0s
# https://gis.stackexchange.com/questions/310885/qgis-3-4-rasterize-creates-layers-with-1-79769e-308-min-max-values
# Final comment is me giving up.
M <- ("/home/simon/Documents/Si Work/PostDoc Work/Kroetz & Dedman Sawfish BRT/Mapping/GIS shapefiles, rasters, etc/Mangrove Rasters/merged_mangroves_NAD83-17.tif")
# class      : RasterLayer
# dimensions : 270, 318, 85860  (nrow, ncol, ncell)
# resolution : 469.4782, 469.4782  (x, y)
# extent     : 423143.8, 572437.9, 2751613, 2878372  (xmin, xmax, ymin, ymax)
# crs        : +proj=utm +zone=17 +ellps=GRS80 +towgs84=0,0,0,0,0,0,0 +units=m +no_defs
# source     : /home/simon/Documents/Si Work/PostDoc Work/Kroetz & Dedman Sawfish BRT/Mapping/GIS shapefiles, rasters, etc/Mangrove Rasters/merged_mangroves_NAD83-17.tif
# names      : merged_mangroves_NAD83.17
# values     : 0, 65535  (min, max)

## qgis raster reprojection warp of merged_mangroves to NAD83-17 changes values from 0:1 to 0:65535
# but plot looks fine

M <- raster(M)
print(M)
plot(M)

dM <- gridDistance(M, origin = 1) # changed origin to 0 since it seems 'actual' values are
plot(dM) # this looks to have worked but the distances are in decimal degrees?? Because the X Y resolution is wrong.

resvars$DistanceToMangroveKm <- rep(NA, nrow(resvars)) # create blank container vec
expvars$DistanceToMangroveKm <- rep(NA, nrow(expvars)) # create blank container vec
grids$DistanceToMangroveKm <- rep(NA, nrow(grids)) # create blank container vec

expvarssp <- SpatialPoints(expvars[, c("lon", "lat")])
resvarssp <- SpatialPoints(resvars[, c("lon", "lat")])
gridssp <- SpatialPoints(grids[, c("lon", "lat")])

crs(M) # +proj=utm +zone=17 +ellps=GRS80 +towgs84=0,0,0,0,0,0,0 +units=m +no_defs
crs(dM) # +proj=utm +zone=17 +ellps=GRS80 +towgs84=0,0,0,0,0,0,0 +units=m +no_defs

crs(expvarssp) <- "+proj=longlat +datum=WGS84 +no_defs +ellps=WGS84 +towgs84=0,0,0" # set CRS for existing projection, points are WGS84 but system doesn't know that
expvarsspNAD <- spTransform(expvarssp, crs(dM)) # then transform to raster'sprojection for matching extraction
crs(expvarsspNAD) # +proj=utm +zone=17 +ellps=GRS80 +towgs84=0,0,0,0,0,0,0 +units=m +no_defs
crs(resvarssp) <- "+proj=longlat +datum=WGS84 +no_defs +ellps=WGS84 +towgs84=0,0,0"
resvarsspNAD <- spTransform(resvarssp, crs(dM)) # convert to raster's projection
crs(gridssp) <- "+proj=longlat +datum=WGS84 +no_defs +ellps=WGS84 +towgs84=0,0,0" # set CRS for existing projection
gridsspNAD <- spTransform(gridssp, crs(dM)) # convert to raster's projection

DSTexpvarssp <- raster::extract(dM, expvarsspNAD, sp = T) # tidyverse_conflicts() ✖ tidyr::extract() masks raster::extract()
DSTresvarssp <- raster::extract(dM, resvarsspNAD, sp = T) # tidyverse_conflicts() ✖ tidyr::extract() masks raster::extract()
DSTgridssp <- raster::extract(dM, gridsspNAD, sp = T) # tidyverse_conflicts() ✖ tidyr::extract() masks raster::extract()

DSTexpvarsspLL <- spTransform(DSTexpvarssp, crs(expvarssp)) # convert from raster projection to original latlon
DSTresvarsspLL <- spTransform(DSTresvarssp, crs(resvarssp)) # convert from raster projection to original latlon
DSTgridsspLL <- spTransform(DSTgridssp, crs(gridssp)) # convert from raster projection to original latlon

expvars[, "DistanceToMangroveKm"] <- (DSTexpvarsspLL$layer) / 1000 # convert to Km from m
resvars[, "DistanceToMangroveKm"] <- (DSTresvarsspLL$layer) / 1000
grids[, "DistanceToMangroveKm"] <- (DSTgridsspLL$layer) / 1000

write.csv(x = expvars, file = "./Raster/5m/ExpvarsDST5.csv", row.names = FALSE)
write.csv(x = resvars, file = "./Raster/5m/ResvarsDST5.csv", row.names = FALSE)
write.csv(x = grids, file = "./Raster/5m/GridsDST5.csv", row.names = FALSE)


# crop mangrove habitats in florida to a smaller extent. Maybe manually. Slightly smaller than GMRTv3_8_20201215topo or maybe even cliprast5. DONE
# Export that. DONE.
# Chris could convert to raster, or I could try in R. See raster::rasterize
# https://github.com/brry/misc/blob/master/shp2raster.R
source("http://raw.githubusercontent.com/brry/misc/master/shp2raster.R")
shp_ras <- shp2raster(
  shpname = "/home/simon/Documents/Si Work/PostDoc Work/Kroetz & Dedman Sawfish BRT/Mapping/GIS shapefiles, rasters, etc/2021_Mangroves_Florida/Mangrove_Habitat_in_Florida_Clip.shp", # single file name like "coolstuff.shp". Ignored if shp is given.
  shp = NULL, # Shapefile Object Spatial*DataFrame. If NULL, it reads shpname with rgdal::readOGR.
  r = NULL, # Target raster, e.g. with raster::raster(other_tif_file)
  # if not given, it is infered from the shapefile extent and cellsize
  ncells = NA, # Approximate number of cells in either direction to determine cellsize.
  cellsize = 5, # Cell size in coordinate units (usually degrees or m). Computed from ncells if NA.
  ncellwarn = 1000, # Warn if there will be more cells than this. To prevent e.g. accidental degrees instead of km.
  column = NA, # Name of column to use for z dimension in raster. Empty string for interactive selection.
  ascname = NA, # Output file name. If NA, inferred from shpname or shp.
  verbose = TRUE) # Report readOGR progress?
# ... More arguments passed to raster::rasterize, like overwrite=TRUE

# Error in shp2raster: Horizontal (1.461) and vertical (1.124) resolutions are too different (diff=0.3, but must be <0.010). Use a smaller cell size to achieve this (currently 5).

# Error in p$rasterize(nrow(x), ncol(x), as.vector(extent(x)), values, background) :Not compatible with requested type: [type=character; target=double].






# Distance from Mangrove 2023-07-21####
M <- ("/home/simon/Documents/Si Work/PostDoc Work/Kroetz & Dedman Sawfish BRT/Mapping/LIDAR/ORNL DAAC CMS/Mangrove_agb_UnitedStates.tif")
M <- raster(M)
library(terra)
M <- terra::rast("/home/simon/Documents/Si Work/PostDoc Work/Kroetz & Dedman Sawfish BRT/Mapping/LIDAR/ORNL DAAC CMS/Mangrove_agb_UnitedStates.tif")
print(M)
# class      : RasterLayer
# dimensions : 19273, 53188, 1025092324  (nrow, ncol, ncell)
# resolution : 0.0002777778, 0.0002777778  (x, y)
# extent     : -94.80675, -80.0323, 24.52163, 29.87524  (xmin, xmax, ymin, ymax)
# crs        : +proj=longlat +datum=WGS84 +no_defs
# source     : Mangrove_agb_UnitedStates.tif
# names      : Band.1
# values     : 0.5241864, 97.45856  (min, max)

# class       : SpatRaster
# dimensions  : 19273, 53188, 1  (nrow, ncol, nlyr)
# resolution  : 0.0002777778, 0.0002777778  (x, y)
# extent      : -94.80675, -80.0323, 24.52163, 29.87524  (xmin, xmax, ymin, ymax)
# coord. ref. : lon/lat WGS 84 (EPSG:4326)
# source      : Mangrove_agb_UnitedStates.tif
# name        :     Band 1
# min value   :  0.5241864
# max value   : 97.4585571
plot(M)
# plot looks fine, extents are huge.

# Crop to grids extent
setwd("/home/simon/Documents/Si Work/PostDoc Work/Kroetz & Dedman Sawfish BRT/")
samples <- read.csv("./AndreaData2022.24.10_data through 2019_DST_daylength_mangroveAGB.csv")
grids <- read.csv(paste0("./SpatJoinExpvars/Grids01_mangroveAGB.csv")) # for (i in c("01", "04", "07", "10")) # just copy the column to the other sheets
gridssf <- sf::st_as_sf(x = grids,
                        coords = c("Longitude", "Latitude"))
M <- terra::crop(x = M, y = gridssf)
print(M)
# class      : RasterLayer
# dimensions : 3495, 5145, 17981775  (nrow, ncol, ncell)
# resolution : 0.0002777778, 0.0002777778  (x, y)
# extent     : -81.76258, -80.33342, 24.99996, 25.97079  (xmin, xmax, ymin, ymax)
# crs        : +proj=longlat +datum=WGS84 +no_defs
# source     : r_tmp_2023-07-21_142656_27256_76498.grd
# names      : Band.1
# values     : 0.5241864, 97.45856  (min, max)
plot(M)

# M <- readAll(M) # otherwise M@data@values are promises with no data
# # https://gis.stackexchange.com/questions/150836/why-does-datavalues-slot-for-rasterlayer-only-contain-logical0-and-not-the-a
# dM <- gridDistance(M, origin = 0) # 0 means all data 0 and above, i.e. not NA calls, i.e. distance from any data?
# plot(dM) # this looks to have worked but the distances are in decimal degrees?? Because the X Y resolution is wrong.
# all(is.na(dM@data@values)) # TRUE
# any(dM@data@values == 0, na.rm = TRUE) # FALSE
# # convert all non-NA M values in 1
# M@data@values[which(!is.na(M@data@values))] <- 1
# dM <- gridDistance(M, origin = 1)
# # crashes R. Too big. Don't need 99.99% of the output though - only the first 200m
# use terra instead

# convert all non-NA M values in 1
M[][which(!is.na(M[]))] <- 1
# convert NaN to NA for terra::distance
M[][which(is.nan(M[]))] <- NA
# dM <- terra::gridDist(x = M, target = 1)
dM <- terra::distance(x = M) # distance is in M. This took ~48 hours to run. Only used 1 core. Progress bar starts with single horizontal line, 4 segments, then populates parallel segments underneath.
terra::writeRaster(x = dM,
                   filename = "/home/simon/Documents/Si Work/PostDoc Work/Kroetz & Dedman Sawfish BRT/Mapping/LIDAR/ORNL DAAC CMS/Mangrove_agb_terra-distance.tif",
                   overwrite = TRUE,
                   verbose = TRUE)
dM[] / 1000 # have a look
# samples$DistanceToMangroveKm <- rep(NA, nrow(samples)) # create blank container vec
# grids$DistanceToMangroveKm <- rep(NA, nrow(grids)) # create blank container vec

# samplessp <- SpatialPoints(samples[, c("Longitude", "Latitude")])
# gridssp <- SpatialPoints(grids[, c("Longitude", "Latitude")])

samplessv <- vect(x = samples[, c("Longitude", "Latitude")],
                  crs = "+proj=longlat +datum=WGS84 +no_defs +ellps=WGS84 +towgs84=0,0,0",
                  geom = c("Longitude", "Latitude"))
gridssv <- vect(x = grids[, c("Longitude", "Latitude")],
                  crs = "+proj=longlat +datum=WGS84 +no_defs +ellps=WGS84 +towgs84=0,0,0",
                  geom = c("Longitude", "Latitude"))

# crs(M) # +proj=utm +zone=17 +ellps=GRS80 +towgs84=0,0,0,0,0,0,0 +units=m +no_defs
# crs(dM) # +proj=utm +zone=17 +ellps=GRS80 +towgs84=0,0,0,0,0,0,0 +units=m +no_defs

# crs(samplessp) <- "+proj=longlat +datum=WGS84 +no_defs +ellps=WGS84 +towgs84=0,0,0"
# samplessvNAD <- spTransform(samplessv, crs(dM)) # convert to raster's projection
# crs(gridssp) <- "+proj=longlat +datum=WGS84 +no_defs +ellps=WGS84 +towgs84=0,0,0" # set CRS for existing projection
# gridssvNAD <- spTransform(gridssv, crs(dM)) # convert to raster's projection

DSTsamplessp <- terra::extract(dM, samplessv, sp = T) # terra extract y must be SpatVector not SpatialPointsDataFrame
DSTgridssp <- raster::extract(dM, gridssv, sp = T) # tidyverse_conflicts() ✖ tidyr::extract() masks raster::extract()

samples$DSTmangroveAGBkm <- DSTsamplessp$`Band 1` / 1000 # convert from M to Km
grids$DSTmangroveAGBkm <- DSTgridssp$`Band 1` / 1000 # convert from M to Km

write.csv(x = samples, file = "./AndreaData2022.24.10_data through 2019_DST_daylength_mangroveAGB_DSTmangroveAGB.csv", row.names = FALSE)
write.csv(x = grids, file = "./SpatJoinExpvars/Grids01_mangroveAGB_DSTmangroveAGB.csv", row.names = FALSE)

# 2023-07-23 need to attach values from nearest raster pixel to samples/grids points####






# crop mangrove habitats in florida to a smaller extent. Maybe manually. Slightly smaller than GMRTv3_8_20201215topo or maybe even cliprast5. DONE
# Export that. DONE.
# Chris could convert to raster, or I could try in R. See raster::rasterize
# https://github.com/brry/misc/blob/master/shp2raster.R
source("http://raw.githubusercontent.com/brry/misc/master/shp2raster.R")
shp_ras <- shp2raster(
  shpname = "/home/simon/Documents/Si Work/PostDoc Work/Kroetz & Dedman Sawfish BRT/Mapping/GIS shapefiles, rasters, etc/2021_Mangroves_Florida/Mangrove_Habitat_in_Florida_Clip.shp", # single file name like "coolstuff.shp". Ignored if shp is given.
  shp = NULL, # Shapefile Object Spatial*DataFrame. If NULL, it reads shpname with rgdal::readOGR.
  r = NULL, # Target raster, e.g. with raster::raster(other_tif_file)
  # if not given, it is infered from the shapefile extent and cellsize
  ncells = NA, # Approximate number of cells in either direction to determine cellsize.
  cellsize = 5, # Cell size in coordinate units (usually degrees or m). Computed from ncells if NA.
  ncellwarn = 1000, # Warn if there will be more cells than this. To prevent e.g. accidental degrees instead of km.
  column = NA, # Name of column to use for z dimension in raster. Empty string for interactive selection.
  ascname = NA, # Output file name. If NA, inferred from shpname or shp.
  verbose = TRUE) # Report readOGR progress?
# ... More arguments passed to raster::rasterize, like overwrite=TRUE

# Error in shp2raster: Horizontal (1.461) and vertical (1.124) resolutions are too different (diff=0.3, but must be <0.010). Use a smaller cell size to achieve this (currently 5).

# Error in p$rasterize(nrow(x), ncol(x), as.vector(extent(x)), values, background) :Not compatible with requested type: [type=character; target=double].



















fivem <- raster(R)
print(fivem)
# class      : RasterLayer
# dimensions : 38354, 47450, 1819897300  (nrow, ncol, ncell)
# resolution : 4e-05, 4e-05  (x, y)
# extent     : -82.16559, -80.26759, 24.51758, 26.05174  (xmin, xmax, ymin, ymax)
# crs        : +proj=longlat +datum=WGS84 +no_defs
# source     : 0.0004deg-res_Everglades_water_land7.tif
# names      : X0.0004deg.res_Everglades_water_land7

# Need to convert from latlon to projected, or do as metres in QGis
# Already has crs, so just transform? See if it works without first??
plot(fivem)




# Distance to Shore 2023-08-30####
library(terra)
# M <- terra::rast("/home/simon/Documents/Si Work/PostDoc Work/Kroetz & Dedman Sawfish BRT/Mapping/GIS shapefiles, rasters, etc/New Water_Land Mask/0.0004deg-res_Everglades_water_land7.tif") # 2023-08-30 new full coverage 0.00004*0.00004 degree res, Si rasterize, 6.8gb
M <- terra::rast("/home/simon/Documents/Si Work/PostDoc Work/Kroetz & Dedman Sawfish BRT/Mapping/GIS shapefiles, rasters, etc/New Water_Land Mask/New Water_Land_5m raster/everglades_land_lessKeys_AK.tif") # 2023-08-30 new full coverage 0.00004*0.00004 degree res, andrea rasterize, 5mb
print(M)
# ORIGINAL
# class      : RasterLayer
# dimensions : 19273, 53188, 1025092324  (nrow, ncol, ncell)
# resolution : 0.0002777778, 0.0002777778  (x, y)
# extent     : -94.80675, -80.0323, 24.52163, 29.87524  (xmin, xmax, ymin, ymax)
# crs        : +proj=longlat +datum=WGS84 +no_defs
# source     : Mangrove_agb_UnitedStates.tif
# names      : Band.1
# values     : 0.5241864, 97.45856  (min, max)

# class       : SpatRaster
# dimensions  : 19273, 53188, 1  (nrow, ncol, nlyr)
# resolution  : 0.0002777778, 0.0002777778  (x, y)
# extent      : -94.80675, -80.0323, 24.52163, 29.87524  (xmin, xmax, ymin, ymax)
# coord. ref. : lon/lat WGS 84 (EPSG:4326)
# source      : Mangrove_agb_UnitedStates.tif
# name        :     Band 1
# min value   :  0.5241864
# max value   : 97.4585571

# NEW
# class       : SpatRaster
# dimensions  : 20455, 30111, 1  (nrow, ncol, nlyr)
# resolution  : 4.746231e-05, 4.746231e-05  (x, y)
# extent      : -81.76249, -80.33335, 24.99999, 25.97083  (xmin, xmax, ymin, ymax)
# coord. ref. : lon/lat WGS 84 (EPSG:4326)
# source      : spat_rGNhZF7JUErrHc6_100503.tif
# categories  : Water_Land
# name        : Water_Land
# min value   :          0
# max value   :          1
# crashes when printing initially, maybe not after terra::crop below? Maybe don't try to save script until it's calmed down.

# need crs to be:
# # crs        : +proj=utm +zone=17 +datum=NAD83 +units=m +no_defs
crs(M)

plot(M)
# plot looks fine, extents are huge.

# Crop to grids extent
setwd("/home/simon/Documents/Si Work/PostDoc Work/Kroetz & Dedman Sawfish BRT/")
grids <- read.csv(paste0("./SpatJoinExpvars/Grids01.csv"))
gridssf <- sf::st_as_sf(x = grids,
                        coords = c("Longitude", "Latitude"))
M <- terra::crop(x = M, y = gridssf)
rm(gridssf)
plot(M)

# could use terra::mask to create a 3rd value for 'outside area of interest':
# terra::distance : "If y is a numeric value, the cells with that value are ignored. That is, distance to or from these cells is not computed (only if grid=FALSE)."
# So potentially if the values of the raster were:
# 0: sea
# 1: land
# 2: outside of the area of interest
# Then I could use 2 to massively limit the calculation job.
# So I need a mask which is the same rectangular extent as the current raster, and the only NA bits are the grids extent (which contains samples)
everglades_land_lessKeys_AK # the land, 1.
# outside area of interest: potentially NA zone in everglades_land_lessKeys_AK
gridsMask_AK # the sea to calc dist for, 0


# hist(M[]) # values were either 1 (fewer) or 2 (more). 2 should be land, is more land present.
M[][which(M[] == 1)] <- NA # try to NA-out 1s which should be sea
plot(M) # worked. Shows as 2 on the plot, but has 2 or nothing.
dM <- terra::distance(x = M) # distance is in M. This took ~48 hours to run. Only used 1 core. Progress bar starts with single horizontal line, 4 segments, then populates parallel segments underneath.
# "computes the distance, for all cells that are NA in SpatRaster x to the nearest cell that is not NA"
terra::writeRaster(x = dM,
                   filename = "/home/simon/Documents/Si Work/PostDoc Work/Kroetz & Dedman Sawfish BRT/Mapping/GIS shapefiles, rasters, etc/New Water_Land Mask/New Water_Land_5m raster/terra-distance.tif",
                   overwrite = TRUE,
                   verbose = TRUE)
dM[] / 1000 # have a look
# samples$DistanceToMangroveKm <- rep(NA, nrow(samples)) # create blank container vec
# grids$DistanceToMangroveKm <- rep(NA, nrow(grids)) # create blank container vec

# samplessp <- SpatialPoints(samples[, c("Longitude", "Latitude")])
# gridssp <- SpatialPoints(grids[, c("Longitude", "Latitude")])
samples <- read.csv("./AndreaData2023-07-31_data-thru-2019.csv")
samplessv <- vect(x = samples[, c("Longitude", "Latitude")],
                  crs = "+proj=longlat +datum=WGS84 +no_defs +ellps=WGS84 +towgs84=0,0,0",
                  geom = c("Longitude", "Latitude"))
gridssv <- vect(x = grids[, c("Longitude", "Latitude")],
                crs = "+proj=longlat +datum=WGS84 +no_defs +ellps=WGS84 +towgs84=0,0,0",
                geom = c("Longitude", "Latitude"))

# crs(M) # +proj=utm +zone=17 +ellps=GRS80 +towgs84=0,0,0,0,0,0,0 +units=m +no_defs
# crs(dM) # +proj=utm +zone=17 +ellps=GRS80 +towgs84=0,0,0,0,0,0,0 +units=m +no_defs

# crs(samplessp) <- "+proj=longlat +datum=WGS84 +no_defs +ellps=WGS84 +towgs84=0,0,0"
# samplessvNAD <- spTransform(samplessv, crs(dM)) # convert to raster's projection
# crs(gridssp) <- "+proj=longlat +datum=WGS84 +no_defs +ellps=WGS84 +towgs84=0,0,0" # set CRS for existing projection
# gridssvNAD <- spTransform(gridssv, crs(dM)) # convert to raster's projection

DSTsamplessp <- terra::extract(dM, samplessv, sp = T) # terra extract y must be SpatVector not SpatialPointsDataFrame
DSTgridssp <- raster::extract(dM, gridssv, sp = T) # tidyverse_conflicts() ✖ tidyr::extract() masks raster::extract()

samples$DSTmangroveAGBkm <- DSTsamplessp$`Band 1` / 1000 # convert from M to Km
grids$DSTmangroveAGBkm <- DSTgridssp$`Band 1` / 1000 # convert from M to Km

write.csv(x = samples, file = "./AndreaData2022.24.10_data through 2019_DST_daylength_mangroveAGB_DSTmangroveAGB.csv", row.names = FALSE)
write.csv(x = grids, file = "./SpatJoinExpvars/Grids01_mangroveAGB_DSTmangroveAGB.csv", row.names = FALSE)


# Distance to shore 2023-09-01 ####
# Gave up trying the above.
# QGis: used Raster > Analysis > Proximity (Raster Distance) on everglades_land_lessKeys_AK (land)
# Set max dist as georeferenced coordinates:8000 which was evidently the same as infinite since it extended to the rectangular boundary of the shape but <took 1 minute anyway
# tried georef coords 10: still full. 1: still. 0.01: too small. 0.1: fine.
# (With resulting DF, clip/mask to grids (water) extent (kinda for the sake of it): raster > extractions > clip raster by mask layer. mask layer: (can't use a raster) gridsMask (is vector pre AK rasterise))
# (Didn't work fuck it, ignore.)
# Actually did do this since it clips it a bit to grids extent but not grids shape, is still a minor improvement.
# Proximity results are in map units though, not metres/km
# Tried with pixel coords not georeferenced, then clipped
# Both results don't seem to be in km/m. Change to projected coords: NAD83(HARN) / Florida GDL Albers, EPSG:3087
# Georef: turned out the same as before, same projection, same location
# Pixel coords: ditto.
# A BUST

# 2023-09-26 QGis ####
# New blank project, load:
# /home/simon/Documents/Si Work/PostDoc Work/Kroetz & Dedman Sawfish BRT/Mapping/GIS shapefiles, rasters, etc/New Water_Land Mask/New Water_Land_5m raster/everglades_land_lessKeys_AK
# https://gis.stackexchange.com/questions/466260/qgis-raster-proximity-distance-results-too-small
# raster > projections > reproject (warp).
# EPSG 4326 to 26917, https://i.stack.imgur.com/pTbrm.png
# Change band 1 to green. Delete bands 2:254
# Raster > analysis > proximity (raster distance)
# Reprojected layer, band1, georef coords., all else default.
# Layer > add > delimited: /home/simon/Documents/Si Work/PostDoc Work/Kroetz & Dedman Sawfish BRT/AndreaData2023-07-31_data-thru-2019.csv
# Select transformation: IGNORE, just close.
# NOTE this is an earlier file: latest is AndreaData2023-08-15_data-thru-2019.rds: join in R after. Presuming same nrows?
samples <- readRDS("/home/simon/Documents/Si Work/PostDoc Work/Kroetz & Dedman Sawfish BRT/AndreaData2023-08-15_data-thru-2019.rds")
samplescsv <- read.csv("/home/simon/Documents/Si Work/PostDoc Work/Kroetz & Dedman Sawfish BRT/AndreaData2023-07-31_data-thru-2019.csv")
# same nrow, fewer cols, fine.
grids <- read.csv(paste0("./SpatJoinExpvars/Grids01.csv"))
# toolbox > raster analysis > sample raster values.
# Input: samples/grids. Raster: proximity raster. Outputs are in METRES regardless of what you label the column!
# Save outputs, Join new data
samples <- readRDS("/home/simon/Documents/Si Work/PostDoc Work/Kroetz & Dedman Sawfish BRT/AndreaData2023-08-15_data-thru-2019.rds")
samplesnewdst <- read.csv("/home/simon/Documents/Si Work/PostDoc Work/Kroetz & Dedman Sawfish BRT/AndreaData2023-09-26_data-thru-2019_DSTKM.csv")
samples$DistanceToShoreKm <- samplesnewdst$DSTKM1 / 1000
saveRDS(object = samples, file = "/home/simon/Documents/Si Work/PostDoc Work/Kroetz & Dedman Sawfish BRT/AndreaData2023-09-26_data-thru-2019.rds")
rm(samples)
rm(samplesnewdst)
grids <- read.csv("/home/simon/Documents/Si Work/PostDoc Work/Kroetz & Dedman Sawfish BRT/SpatJoinExpvars/Grids01_DSTKM.csv")
for (i in c("01", "04", "07", "10")) {
  tmp <- read.csv(paste0("/home/simon/Documents/Si Work/PostDoc Work/Kroetz & Dedman Sawfish BRT/SpatJoinExpvars/Grids", i, ".csv"))
  tmp$DistanceToShoreKm <- grids$DSTKM1 / 1000
  write.csv(x = tmp,
            file = paste0("/home/simon/Documents/Si Work/PostDoc Work/Kroetz & Dedman Sawfish BRT/SpatJoinExpvars/Grids", i, ".csv"),
            row.names = FALSE)
}
rm(list = c("i", "grids", "tmp"))
