# Folder loop template
# Runs through all Rds files in a folder, performs an action & saves to another folder

# cmpfun(Eddy)
# Eddy() # or Eddy(machine = "/media/Seagate/Work/")
Eddy <- function(machine = "/home/simon/Documents/Si Work/",
                 loadlistcompare = TRUE) {

  # library(ncdf4) #open & extract netcdf file, not required in loop after
  library(lubridate) # manipulate date in netcdf & df_i$date
  library(dplyr)
  library(magrittr) #for %<>% near bottom
  library(sf)
  library(data.table)
  # library(ggplot2) #only for plotting optional
  library(beepr)
  options(error = function() beep(9))  # give warning noise if it fails
  setwd(paste0(machine, "Blocklab/MapData/Eddies/"))
  library(compiler)

  # machine <- "/home/simon/Documents/Si Work/" #Nautilus
  # machine <- "/media/Seagate/Work/" #Poseidon
  loadloc = paste0(machine, "Blocklab/abft_diving/All_Daily/") #ensure trailing /slash
  # loadloc = paste0(machine, "Blocklab/abft_diving/8_Chl_append/") #ensure trailing /slash
  # saveloc = paste0(machine, "Blocklab/abft_diving/9_eddy_append/") #ensure trailing /slash
  # whichfiles <- ".Rds" # "5112003_L231-0194_L_D" #

  # Add error to fish position
  fishErrLat <- 1.9 #+-1.9 degrees latitude
  fishErrLon <- 0.77 #+-0.77 longitude.
  # Could instead use 95%CI polygons, see ConfidenceIntervalPointsToPoly.R

  #netcdf wrangling eddy####

  # Notes about AVISO meta3.1exp:
  # speed contour = inside ring. effective contour = outside ring. Have SSH for both.
  # Run code for effective contour THEN for speed contour, with speed overriding effective.
  # Do anything with amplitude?
  # Speed average? Only within speed contour.
  # uavg_profile: Speed averaged values from the effective contour inwards to the smallest contour, evenly spaced points
  ## could use this, doesn't cover within speed contour? or smallest contour? Same thing?

  # And need to do this 6 times, for long/short/untracked, cyclonic & anticyclonic
  # And split into 3.1exp DT & 3.2exp NRT, 1993/01/01 - 2020/03/07, & 2020/03/08 onwards, at 2022-02-22.
  # NRT only has 1 file for cyclonic & 1 for anticyclonic
  # And then make all speeds negative for cyclonic
  # Check my stocks paper results/discussion are correct that cyclonic is NEGATIVE

  # Currently do:
  # > speed_average {average speed of the contour defining the radius scale L, cm/s}
  # > speed_radius {radius of a circle whose area is equal to that enclosed by the contour of maximum circum-average speed, Km}
  # > track {eddy identification number}
  # > cyclonicAmp {cyclonic_type: flow orientation of eddies -1 is Cyclonic and 1 is Anticyclonic.
  # Times amplitude: magnitude of the height difference between the extremum of SLA within the eddy and the SLA around the contour defining the eddy perimeter: cm}
  # > EdCentroidDist {Km}
  # > EddySpeedAmp: speed_average * cyclonicAmp {cm2/s but meaningless; higher positive/negative values are bigger & faster}

  # Proposal for AVISO3:
  # directly associate the fish box with the eddy's contour (contour of maximum speed or effective contour) and choose which one has the greatest overlap
  # record the area of overlap between the fish box and the contour to chose when there are multiple overlaps the largest value
  # To gain time you should loop over the fish data you have, and search at the date of the fish a restricted area (+/3° for example around the fish), and search for overlaps in that area, because searching overlaps is a costly operation.




  # eddy <- nc_open(filename = "eddy_trajectory_dt_2.0_19930101_20200307.nc", verbose = T)
  # range(ncvar_get(eddy, "longitude"))
  # 0.0000 359.9994 : aviso2
  # -47.5480 372.9487 : aviso 3
  # One would expect longitudes to be either 0:360 or -180:180.
  # Cori Pegliasco @ AVISO: add 360 to negative values remove 360 for the values > 360° to get the 0-360° longitude range.

  # 3.1 https://www.aviso.altimetry.fr/en/data/products/value-added-products/global-mesoscale-eddy-trajectory-product/meta3-1-exp-dt.html
  # long series: max 7.1 Gb,   shorts series: max 510 Mb,   untracked series: max 95 Mb
  # https://data.aviso.altimetry.fr/aviso-gateway/data/META3.1exp_DT/META3.1exp_DT_allsat/

  # 3.2 NRT https://www.aviso.altimetry.fr/en/data/products/value-added-products/global-mesoscale-eddy-trajectory-product/meta3-2-exp-nrt.html
  # https://www.aviso.altimetry.fr/en/my-aviso-plus/my-products.html
  # https://tds.aviso.altimetry.fr/thredds/L4/L4-EDDY.html



  # eddy <- nc_open(filename = "eddy_trajectory_2.0exp_19930101_20180118.nc", verbose = T)
  eddy <- nc_open(filename = "eddy_trajectory_dt_2.0_19930101_20200307.nc", verbose = T) # 2021-08-09 update
  range(ncvar_get(eddy, "longitude")) #0.0000 359.9994 (previous) # -47.5480 372.9487 (2021-08-09 update. BAD)
  # Emailed AVISO helpdesk about this, await reply ####
  # they replied, check email
  # -98:36 in +-180space is NOT just a case of adding 180. 0:180 are unchanged, -0:-180 are flip reversed
  # so needs to be between 0:36 OR (360-98):360 == <36 OR >262. 98+36=134, 134/360=0.372
  LonIdx <- ncvar_get(eddy, "longitude") < 36 | ncvar_get(eddy, "longitude") > 262
  summary(ncvar_get(eddy, "longitude"))
  # Min. 1st Qu.  Median    Mean 3rd Qu.    Max.
  # 0.0   125.7   201.7   197.2   275.2   360.0
  summary(ncvar_get(eddy, "longitude")[LonIdx])
  # Min. 1st Qu.  Median    Mean 3rd Qu.    Max.
  # 0.0   272.0   309.5   262.5   333.9   360.0
  # This is WORKING HERE
  length(ncvar_get(eddy, "longitude")) # 25871877
  length(which(ncvar_get(eddy, "longitude") < 36)) #1545998
  length(which(ncvar_get(eddy, "longitude") > 262)) #7388112
  # 1545998 + 7388112 = 8934110/25871877 = 34%
  length(which(LonIdx)) #8934110 CORRECT
  LatIdx <- ncvar_get(eddy, "latitude") < 65 & ncvar_get(eddy, "latitude") > 8
  LonLatIdx <- LonIdx & LatIdx
  which(LonLatIdx) #n=3358057 latlon subset, need to pull data at these latlons AND correct times
  # # Can I subset by this for a smaller file with quicker processing?
  # # 3358057/25871877 = 0.13 = 14% original, 7X smaller
  NAtlEddy <- data.frame(latitude = ncvar_get(eddy, "latitude")[LonLatIdx],
                         longitude = ncvar_get(eddy, "longitude")[LonLatIdx], #isn't capturing all numbers
                         time = ncvar_get(eddy, "time")[LonLatIdx], #"days since 1950-01-01 00:00:00 UTC"
                         amplitude = ncvar_get(eddy, "amplitude")[LonLatIdx],
                         cyclonic_type = ncvar_get(eddy, "cyclonic_type")[LonLatIdx],
                         speed_average = ncvar_get(eddy, "speed_average")[LonLatIdx],
                         speed_radius = ncvar_get(eddy, "speed_radius")[LonLatIdx],
                         track = ncvar_get(eddy, "track")[LonLatIdx])
  # # # convert time to days. lubridate 1950-01-01 + vals
  startdate <- ymd("1950-01-01")
  NAtlEddy$date <- startdate + NAtlEddy$time
  NAtlEddy <- NAtlEddy[,-3] #delete eddy$time
  # startdate + 24854 # "2018-01-18" final date. Chelton/Schlax data
  # http://wombat.coas.oregonstate.edu/eddies/index.html ends 2015
  NAtlEddy$cyclonicAmp <- NAtlEddy$cyclonic_type * NAtlEddy$amplitude #create single metric
  NAtlEddy <- within(NAtlEddy, rm(cyclonic_type, amplitude)) #remove parent cols
  NAtlEddy[which(NAtlEddy$longitude > 180), "longitude"] <- -(360 - NAtlEddy[which(NAtlEddy$longitude > 180), "longitude"])
  NAtlEddy$speed_radius <- NAtlEddy$speed_radius*1000 #convert radius from km to m to align with projected map crs6931
  saveRDS(object = NAtlEddy, file = "NAtlEddy.Rds")

  #Spatial transform eddy####
  # eddy <- readRDS("NAtlEddy.Rds")
  # # Convert eddy to simple features, using WGS84 CRS
  # sf_eddy <- st_as_sf(eddy,  coords = c("longitude", "latitude"), crs = 4326)
  # rm(eddy)
  # # Transform from geographical to projected so we can buffer correctly. CRS for NAtl
  # sf_eddy <- st_transform(sf_eddy, 6931) # NAtl https://epsg.io/6931 unit: metre
  # saveRDS(object = sf_eddy, file = "sf_eddy.Rds")

  #Spatial buffer eddy####
  sf_eddy <- readRDS("sf_eddy.Rds")
  # Buffer the eddy points based on their radii
  # seq(from = 1, to = 3639209, length.out = 11)
  #do this as a seq or cut based on file size & your memory###
  # sf_eddy01 <- sf_eddy[1:363921,]
  # sf_eddy_buffered01 <- st_buffer(sf_eddy01, dist = sf_eddy01$speed_radius)
  # rm(sf_eddy01)
  # saveRDS(object = sf_eddy_buffered01, file = "sf_eddy_buffered01.Rds")
  # rm(sf_eddy_buffered01)
  # sf_eddy02 <- sf_eddy[363922:727842,]
  # sf_eddy_buffered02 <- st_buffer(sf_eddy02, dist = sf_eddy02$speed_radius)
  # rm(sf_eddy02)
  # saveRDS(object = sf_eddy_buffered02, file = "sf_eddy_buffered02.Rds")
  # rm(sf_eddy_buffered02)
  # sf_eddy03 <- sf_eddy[727843:1091763,]
  # sf_eddy_buffered03 <- st_buffer(sf_eddy03, dist = sf_eddy03$speed_radius)
  # rm(sf_eddy03)
  # saveRDS(object = sf_eddy_buffered03, file = "sf_eddy_buffered03.Rds")
  # rm(sf_eddy_buffered03)
  # sf_eddy04 <- sf_eddy[1091764:1455684,]
  # sf_eddy_buffered04 <- st_buffer(sf_eddy04, dist = sf_eddy04$speed_radius)
  # rm(sf_eddy04)
  # saveRDS(object = sf_eddy_buffered04, file = "sf_eddy_buffered04.Rds")
  # rm(sf_eddy_buffered04)
  # sf_eddy05 <- sf_eddy[1455685:1819605,]
  # sf_eddy_buffered05 <- st_buffer(sf_eddy05, dist = sf_eddy05$speed_radius)
  # rm(sf_eddy05)
  # saveRDS(object = sf_eddy_buffered05, file = "sf_eddy_buffered05.Rds")
  # rm(sf_eddy_buffered05)
  # sf_eddy06 <- sf_eddy[1819606:2183525,]
  # sf_eddy_buffered06 <- st_buffer(sf_eddy06, dist = sf_eddy06$speed_radius)
  # rm(sf_eddy06)
  # saveRDS(object = sf_eddy_buffered06, file = "sf_eddy_buffered06.Rds")
  # rm(sf_eddy_buffered06)
  # sf_eddy07 <- sf_eddy[2183526:2547446,]
  # sf_eddy_buffered07 <- st_buffer(sf_eddy07, dist = sf_eddy07$speed_radius)
  # rm(sf_eddy07)
  # saveRDS(object = sf_eddy_buffered07, file = "sf_eddy_buffered07.Rds")
  # rm(sf_eddy_buffered07)
  # sf_eddy08 <- sf_eddy[2547447:2911367,]
  # sf_eddy_buffered08 <- st_buffer(sf_eddy08, dist = sf_eddy08$speed_radius)
  # rm(sf_eddy08)
  # saveRDS(object = sf_eddy_buffered08, file = "sf_eddy_buffered08.Rds")
  # rm(sf_eddy_buffered08)
  # sf_eddy09 <- sf_eddy[2911368:3275288,]
  # sf_eddy_buffered09 <- st_buffer(sf_eddy09, dist = sf_eddy09$speed_radius)
  # rm(sf_eddy09)
  # saveRDS(object = sf_eddy_buffered09, file = "sf_eddy_buffered09.Rds")
  # rm(sf_eddy_buffered09)
  # sf_eddy10 <- sf_eddy[3275289:3639209,]
  # sf_eddy_buffered10 <- st_buffer(sf_eddy10, dist = sf_eddy10$speed_radius)
  # rm(sf_eddy10)
  # saveRDS(object = sf_eddy_buffered10, file = "sf_eddy_buffered10.Rds")
  # rm(sf_eddy_buffered10)
  # rm(sf_eddy)
  # sf_eddy_buffered01 <- readRDS("sf_eddy_buffered01.Rds")
  # sf_eddy_buffered02 <- readRDS("sf_eddy_buffered02.Rds")
  # sf_eddy_buffered03 <- readRDS("sf_eddy_buffered03.Rds")
  # sf_eddy_buffered04 <- readRDS("sf_eddy_buffered04.Rds")
  # sf_eddy_buffered05 <- readRDS("sf_eddy_buffered05.Rds")
  # sf_eddy_buffered06 <- readRDS("sf_eddy_buffered06.Rds")
  # sf_eddy_buffered07 <- readRDS("sf_eddy_buffered07.Rds")
  # sf_eddy_buffered08 <- readRDS("sf_eddy_buffered08.Rds")
  # sf_eddy_buffered09 <- readRDS("sf_eddy_buffered09.Rds")
  # sf_eddy_buffered10 <- readRDS("sf_eddy_buffered10.Rds")
  # sf_eddy_buffered <- rbind(sf_eddy_buffered01,
  #                           sf_eddy_buffered02,
  #                           sf_eddy_buffered03,
  #                           sf_eddy_buffered04,
  #                           sf_eddy_buffered05,
  #                           sf_eddy_buffered06,
  #                           sf_eddy_buffered07,
  #                           sf_eddy_buffered08,
  #                           sf_eddy_buffered09,
  #                           sf_eddy_buffered10)
  # rm(list = c("sf_eddy_buffered01",
  #             "sf_eddy_buffered02",
  #             "sf_eddy_buffered03",
  #             "sf_eddy_buffered04",
  #             "sf_eddy_buffered05",
  #             "sf_eddy_buffered06",
  #             "sf_eddy_buffered07",
  #             "sf_eddy_buffered08",
  #             "sf_eddy_buffered09",
  #             "sf_eddy_buffered10"))
  # # sf_eddy_buffered <- st_buffer(sf_eddy, dist = sf_eddy$speed_radius)
  # # rm(sf_eddy)
  # saveRDS(object = sf_eddy_buffered, file = "sf_eddy_buffered.Rds")


  #NETCDF explore section####
  #Delete this?
  # amplitude: magnitude of the height difference between the extremum of SLA within the eddy and the SLA around the contour defining the eddy perimeter: cm
  # I want this. Are cyclonic & anticyclonic both positive?
  # range(ncvar_get(eddy, "amplitude")) #1:48.6011 YES
  # Can I combine cyclonic & anticyclonic into 1 variable by making anticyclonic negative?

  # cyclonic_type: flow orientation of eddies -1 is Cyclonic and 1 is Anticyclonic
  # well THAT's unintuitive, no? Which one do I care about? / which will tuna prefer vs avoid? Gaube/Braun paper
  # northern hemisphere: counterclockwise: cyclonic: centre cooler & lower, "cold core eddy"
  # Coldcore cyclonic: upwell nutrients. Warmcore anticyclonic: "window to the mesopelagic"
  # https://www2.whoi.edu/staff/dmcgillicuddy/wp-content/uploads/sites/73/2018/06/gaube_et_al_2018_plus_SOM.pdf

  # ncvar_get(eddy, "cyclonic_type")[80000:81000]

  # observation_number: observation sequence number, days from eddy start
  # Don't care?

  # observation_flag: flag indicating if the value is interpolated between two observations or not (0: observed, 1: interpolated)
  # Don't care

  # speed_average: average speed of the contour defining the radius scale L
  # eddy[["var"]][["speed_average"]][["units"]] #"cm/s"

  # speed_radius: radius of a circle whose area is equal to that enclosed by the contour of maximum circum-average speed
  # eddy[["var"]][["speed_radius"]][["units"]] # "km"
  # Essentially bounding circle for the eddy?
  # Latlons are 4dp precision, how big is a 0.0001^2 degree box?
  # https://en.wikipedia.org/wiki/Decimal_degrees
  # 11m2 @ equator, 10@23N, 8@45N, 4@67N == TINY
  # WAY smaller than the latlon res/error of the fish SSM position
  # which is +-1.9 degrees latitude +-0.77 longitude.
  # max diameter for an eddy: 700km latitudes <25°lat, 400km for latitudes >25°
  # =latlon position +-2.5 = +-200km@45n
  # ncvar_get(eddy, "speed_radius") #range 7 403, mean 82
  # So for each eddy: latlon centroid position (decDeg) + radius (km) = latlon box around each eddy per day
  # Coarse box, better if it was a grid of miniboxes which was roughly circular but let's cross that bridge later
  # or can I do this in R, latlon+r= circular polygon with features (amplitude, date, etc)
  # buf <- st_buffer(geom, dist = 30000) st_buffer(latlon, dist = speed_radius)
  # https://postgis.net/docs/ST_Buffer.html
  # Units of radius are measured in units of the spatial reference system
  # "People often make the mistake of using this function to try to do radius searches. Creating a buffer to a radius search is slow and pointless. Use ST_DWithin instead."
  # https://postgis.net/docs/ST_DWithin.html
  # boolean ST_DWithin(geography gg1, geography gg2, double precision distance_meters);
  # Returns true if the geometries are within the specified distance of one another.
  # st_is_within_distance(x, y, dist, sparse = TRUE) #probably want sparse false
  # https://github.com/r-spatial/sf/issues/419
  # "I decided to bring st_is_within_distance back to sf, but for sparse matrices only. If you can hold dense matrices, you could already do
  # st_distance(x, y) <= dist
  # to obtain the dense logical matrix; in case the dense matrix is too large to hold in memory, st_is_within_distance now returns you the sparse representation.
  # then use an intersection function or %in% to append eddy features to track if XYT fits in any of them?
  # https://cran.r-project.org/web/packages/spdep/vignettes/nb_sf.html
  # sf functions (st_relate, st_is_within_distance, st_centroid, etc.) appear to be an order of magnitude slower than equivalent sp/spdep/rgeos functions (poly2nb, dnearneigh, gCentroid, etc.)
  # sp::spDists(x,y) x is Aviso converted to spatial object, y is df_i (ditto)
  # returns matrix of distances. If [returned] < speed_radius + error buffer AND date is the same then append?
  # include error buffer or not?
  # If I add error buffer then fish is allowed to be further away for eddy to count.
  # water outside of eddy radius still likely affected by eddy.
  # Mean eddy radius = 82km ~= 1° @ 45N, so 2° diameter
  # Fish can be 1.9° lat away due to error and still count as within range

  # time: days since 1950-01-01 00:00:00 UTC
  # Need as index. Have converted
  # Can use this to subset permutation space, only test overlaps when dates match

  # track: eddy identification number
  # Don't care?
  # ncvar_get(eddy, "track")

  # nc_close(eddy) #close connection
  # saveRDS(object = z, file = "ETOP_z.Rds")
  # saveRDS(object = lon, file = "lon.Rds")
  # saveRDS(object = lat, file = "lat.Rds")
  # rm(list = c("z", "lat", "lon", "eddy", "LatIdx", "LonIdx")

  #load eddy & run loop####
  sf_eddy_buffered <- readRDS(paste0(machine, "Blocklab/MapData/Eddies/sf_eddy_buffered.Rds"))
  sf_eddy_buffered <- within(sf_eddy_buffered, rm(cyclonic_type, amplitude)) #remove parent cols, should do upstream in NAtl process
  colnames(sf_eddy_buffered)[which(colnames(sf_eddy_buffered) == "date")] <- "Date" #replace/clean/rename colnames by name not number reference

  setwd(loadloc) #run all as chunk
  # loadlist <- list.files(pattern = whichfiles) #list files based on specified pattern above
  # loadlist <- loadlist[96:167] #96 missed, 5107036 155mb, 125 5112003 381mb
  # } #first run chunk

  # {#second runchunk
  # for (i in loadlist) { #sequential # i <- loadlist[1]
  # df_i <- readRDS(i) #assign file to name, prepend with x to avoid numerical named object
  df_i <- readRDS("AllDailies_ChlA.Rds")
  df_i$speed_average <- as.numeric(rep(NA, nrow(df_i)))
  df_i$speed_radius <- as.numeric(rep(NA, nrow(df_i)))
  df_i$track <- as.numeric(rep(NA, nrow(df_i)))
  df_i$cyclonicAmp <- as.numeric(rep(NA, nrow(df_i)))
  df_i$EdCentroidDist <- as.numeric(rep(NA, nrow(df_i)))
  AllDailies <- df_i # for later if loadlistcompare=F else overwritten
  setDT(AllDailies) # convert to data.table without copy

  #loadlist comparison chunk####
  if (loadlistcompare) {
    savetarget <- readRDS("AllDailies_Eddy.Rds")
    savelist <- paste0(savetarget$fishID, "_", savetarget$Date) #list files based on specified pattern above
    loadlist <- paste0(df_i$fishID, "_", df_i$Date) #list files based on specified pattern above
    difflist <- which(!loadlist %in% savelist)

    if (length(difflist) == 0) { # if there are no differences, left join existing Eddy, to updated (typically) Chl. save, clean, close
      library(dplyr)
      # masked from raster: intersect, select, union
      # masked from stats: filter, lag
      # masked from base: intersect, setdiff, setequal, union
      library(magrittr)
      # masked from raster: extract
      savetarget %<>% dplyr::select(Date, fishID, speed_average, speed_radius, track, cyclonicAmp, EdCentroidDist) # remove extra col
      df_i %<>%
        select(-speed_average, -speed_radius, -track, -cyclonicAmp, -EdCentroidDist) %>% # remove NA column first
        left_join(savetarget) # Joining, by = c("Date", "fishID")
      saveRDS(object = df_i, file = paste0(loadloc, "AllDailies_Eddy.Rds"))
      rm(list = ls()) #remove all objects
      beep(8) #notify completion
      stop("Success: Eddy file already existed; data were joined successfully")
      lapply(names(sessionInfo()$loadedOnly), require, character.only = TRUE)
      invisible(lapply(paste0('package:', names(sessionInfo()$otherPkgs)), detach, character.only = TRUE, unload = TRUE, force = TRUE))
      gc() #garbage collection, free up memory
    } # close if if (length(difflist) == 0)

    if (length(difflist) != 0) {
      print(paste0(length(savelist[which(savelist %in% loadlist)]), " fishID days present in old AllDailies & also present in new AllDailies; merging in"))
      library(data.table)
      AllDailies <- df_i
      setDT(AllDailies) # convert to data.table without copy
      setDT(savetarget) # convert to data.table without copy
      AllDailies[savetarget, on = c("Date", "fishID"), speed_average := i.speed_average]
      AllDailies[savetarget, on = c("Date", "fishID"), speed_radius := i.speed_radius]
      AllDailies[savetarget, on = c("Date", "fishID"), track := i.track]
      AllDailies[savetarget, on = c("Date", "fishID"), cyclonicAmp := i.cyclonicAmp]
      AllDailies[savetarget, on = c("Date", "fishID"), EdCentroidDist := i.EdCentroidDist]
      print(paste0(length(difflist), " fishID days present in new AllDailies & not present in old"))
      AllDailies <<- df_i # save updated full object for later
      df_i <- df_i[difflist,] # subset df_i to fishIDdays present in new AllDailies & not present in old
      rm("loadlist", "savelist", "difflist")
    } # close if (length(difflist) != 0)
  } # close loadlistcompare

  if (!all(is.na(df_i$lat))) { # if not all lats are NA, i.e. there's something to be done
    df_nona <- df_i[!is.na(df_i$lat),] # omit NA lat
    df_nona <- df_nona[!is.na(df_nona$lon),] # omit NA lat

    # error polygon around fish points
    df_nona$buffer <- rep(NA, nrow(df_nona)) # add NA
    df_nona$buffer <- paste0('POLYGON((',
                             df_nona$lon - fishErrLon, ' ', df_nona$lat + fishErrLat, ',',
                             df_nona$lon + fishErrLon, ' ', df_nona$lat + fishErrLat, ',',
                             df_nona$lon + fishErrLon, ' ', df_nona$lat - fishErrLat, ',',
                             df_nona$lon - fishErrLon, ' ', df_nona$lat - fishErrLat, ',',
                             df_nona$lon - fishErrLon, ' ', df_nona$lat + fishErrLat, '))')
    # Convert fish to simple features, using WGS84 CRS
    df_isf <- st_as_sf(df_nona, wkt = 'buffer', crs = 4326)
    # Transform from geographical to projected
    df_isf <- st_transform(df_isf, 6931) %>% dplyr::select(Date, Index, fishID) # reduce size for speedier joins later

    #Plot####
    # natlantic <- read_sf(paste0(machine, "Blocklab/iccat_SSM_data/outputs/CroppedMap/Crop_Map.shp")) %>%
    #   sf::st_set_crs(4326) %>%
    #   st_transform(6931)
    # natlanticextents <- data.frame(lon = c(-95,35), #set manual extents to force the same map size each time
    #                                lat = c(10,65)) #tightened as display expands a buffer, data are -98W:36E & 8N:65N
    # extents <- sf::st_as_sf(natlanticextents, coords = c("lon","lat")) %>%
    #   sf::st_set_crs(4326) %>%
    #   st_transform(6931)
    # library(ggspatial)
    # g <- ggplot() +
    #   annotation_spatial(natlantic, fill = "grey", lwd = 0) + #layer_spatial trains scales, annotation_ doesnt
    #   layer_spatial(extents, size = 0) +
    #   geom_sf(data = sf_eddy_buffered[1:2000,], aes(fill = Date)) +
    #   geom_sf(data = df_isf[1:2000,], aes(fill = Date))
    # print(g)

    # subset by fish date overlap, reducing CPU & RAM use, vastly speeding up
    sebDateTF <- which(sf_eddy_buffered$Date %in% df_isf$Date)
    sebDateSub <- sf_eddy_buffered[sebDateTF,]
    rm(sebDateTF)

    fishlist <- unique(df_isf$fishID)
    for (i in fishlist) { # i <- fishlist[1]
      # overlap join loop####
      fishNearEddies <- NULL
      EdCentroidDist <- NULL
      counter <- 1
      df_isfi <- df_isf[which(df_isf$fishID == i),] #subset to each fish
      ofhowmany <- length(df_isfi$Date)
      # pb <- txtProgressBar(min = 1, max = ofhowmany, style = 3) # create progress bar
      for (thisDate in df_isfi$Date) {
        # setTxtProgressBar(pb, counter)
        thisFishRow <- df_isfi[df_isfi$Date == thisDate, ] #will be 1 row per day. Might have multiple same days for AllDailies though, = multirow df. Hence subsetting by unique fish ID
        thisEddyRow <- sebDateSub[sebDateSub$Date == thisDate, ] #all eddies that day, could be multi rows
        overlapToday <- st_join(thisFishRow, thisEddyRow, left = F) #will join only if they spatial intersect and (already) time match
        if (nrow(overlapToday) > 0) {
          # now need to join based on closest centroid and NOT on highest overlap
          overlapEddies <- thisEddyRow[thisEddyRow$track %in% overlapToday$track,] #subset TER by overlap tracks
          fishcentroid <- st_centroid(thisFishRow)
          eddycentroid <- st_centroid(overlapEddies)
          fishEdDists <- st_distance(x = fishcentroid, y = eddycentroid, by_element = TRUE) #result vector corresponding to overlapEddies rownumbers
          fishNearEddies <- rbind(fishNearEddies, overlapEddies[which.min(fishEdDists),]) #row index for overlapEddies, no index but has Date
          EdCentroidDist <- rbind(EdCentroidDist, as.numeric(min(fishEdDists)))
        } #close if
        print(paste0(counter, " of ", ofhowmany, " fish days", "; ", i, "; ", which(fishlist == i), " of ", length(fishlist)))
        counter <- counter + 1
      } #close for
      # close(pb)

      if (!is.null(fishNearEddies)) {  #if there are overlaps, do processing. If not it'll fail

        fishNearEddies %<>%
          as.data.frame() %>% # convert to nonspatial so I can remove buffer column
          dplyr::select(-geometry) %>% # remove geometry column. Attributes still remain. Whatever? (need to use st_drop_geometry or whatever)
          cbind(EdCentroidDist) %>%#add to FNE as column
          left_join(df_isfi) %>% #Joining, by = "Date"
          dplyr::select(-buffer)

        # rm(list = c("df_isf","EdCentroidDist", # "sebDateSub", , "pb", "sf_eddy_buffered",
        #             "eddycentroid", "fishcentroid", "overlapEddies",
        #             "overlapToday", "thisEddyRow", "thisFishRow", "fishEdDists",
        #             "counter", "thisDate", "ofhowmany"))
        # gc()

        #bigfile 5112003 section####
        # saveRDS(object = fishNearEddies, file = paste0(saveloc,"fishNearEddies5112003.Rds"))
        # # nrow(df_i)/2 #8476160
        # df_i <- df_i[1:8476160,]
        # saveRDS(object = df_i, file = paste0(saveloc,"df_iA5112003.Rds"))
        # fishNearEddies <- readRDS(file = paste0(saveloc,"fishNearEddies5112003.Rds"))
        # df_i %<>% left_join(fishNearEddies) # only joins on "Date"
        # saveRDS(object = df_i, file = paste0(saveloc,"df_iAjoin5112003.Rds"))
        # gc()
        # #then run interpol section below to df_i %<>% select
        # saveRDS(object = df_i, file = paste0(saveloc,"df_iAjoined5112003.Rds"))
        # df_i <- df_i[8476161:16952320,]
        # saveRDS(object = df_i, file = paste0(saveloc,"df_iB5112003.Rds"))
        # fishNearEddies <- readRDS(file = paste0(saveloc,"fishNearEddies5112003.Rds"))
        # df_i %<>% left_join(fishNearEddies) # only joins on "Date"
        # saveRDS(object = df_i, file = paste0(saveloc,"df_iBjoin5112003.Rds"))
        # gc()
        # #run interpol section below to df_i %<>% select, include L378 intFromTo<-
        # saveRDS(object = df_i, file = paste0(saveloc,"df_iBjoined5112003.Rds"))
        # df_i <- readRDS(file = paste0(saveloc,"df_iAjoined5112003.Rds"))
        # df_iB <- readRDS(file = paste0(saveloc,"df_iBjoined5112003.Rds"))
        # df_i <- rbind(df_i, df_iB)

        # print(paste0(which(loadlist == i), " of ", length(loadlist), "; adding Eddy data to ", i))
        # df_i %<>% left_join(fishNearEddies) # joins on "Date", Index & fishID but only for first one
        # Need to use data.table join

        setDT(df_i) # convert to data.table without copy
        setDT(fishNearEddies) # convert to data.table without copy
        # join and update "df_i" by reference, i.e. without copy
        # https://stackoverflow.com/questions/44930149/replace-a-subset-of-a-data-frame-with-dplyr-join-operations
        # If you want to return only fishNearEddies that have a matching alldaily (i.e. rows where the key is in both tables), set the nomatch argument of data.table to 0.
        # nomatch isn't relevant together with :=, ignoring nomatch
        df_i[fishNearEddies, on = c("Date", "fishID"), speed_average := i.speed_average] # this adds all 5 cols & gives them ALL the speed_average value
        df_i[fishNearEddies, on = c("Date", "fishID"), speed_radius := i.speed_radius] # this just swaps it for speed_radius
        df_i[fishNearEddies, on = c("Date", "fishID"), track := i.track] # and so on
        df_i[fishNearEddies, on = c("Date", "fishID"), cyclonicAmp := i.cyclonicAmp]
        df_i[fishNearEddies, on = c("Date", "fishID"), EdCentroidDist := i.EdCentroidDist] #meaning all 5 are this value.


        # #interpolation####
        # #interpolates minutely values which are no longer present
        # # which row index numbers of df_i are 00:01:00?
        # # df_iDays <- df_isfi[!is.na(df_isfi$Date),] #subset data rows only
        # # which cyclonicAmp are !NA?
        # eddyNotNA <- !is.na(df_isfi$cyclonicAmp)
        # # for those rows, which have a previous row which is also !NA?
        # eddyToday <- which(eddyNotNA) #which rownumbers are TRUE?
        # # if the first row is TRUE then that row-1 = 0th row which breaks indexing
        # if (eddyToday[1] == 1) eddyToday <- eddyToday[2:length(eddyToday)]
        # eddyYesterday <- !is.na(df_isfi$cyclonicAmp[eddyToday - 1]) #which of their previous rownumbers are TRUE?
        # dfiDInterpTo <- eddyToday[eddyYesterday] #row numbers in df_isfi to interpolate TO
        # dfiInterpFrom <- df_isfi$Index[dfiDInterpTo - 1] #row numbers in df_isfi to interpolate FROM creates index for dfi rows
        # dfiInterpTo <- df_isfi$Index[dfiDInterpTo] #row numbers in df_isfi to interpolate TO creates index for dfi rows
        # tointerpol <- c("speed_average", "speed_radius", "cyclonicAmp", "EdCentroidDist") #desired column(s) in loadloc files list to interpolate
        # intFromTo <- data.frame(from = dfiInterpFrom, to = dfiInterpTo) #df of those two, creating row-pairs of 1st-2nd, 2nd-3rd etc, to interpolate between
        # # intFromTo <- intFromTo - 8476160 # for second half of bigfile125
        # for (k in tointerpol) { #loop through column options chosen to interpolate by user
        #   for (j in 1:nrow(intFromTo)) { #loop through each rowpair to interpolate ##should do as apply function?
        #     n <- intFromTo[j,2] - intFromTo[j,1] + 1 #n is row#2 - row#1 (diff) but +1 as interpolate function includes (given) first & last values we already have
        #     interpoli <- approx(x = c(df_i[intFromTo[j,1], k],
        #                               df_i[intFromTo[j,2], k]),
        #                         n = n) # interpolate between those values
        #     interpolivalues <- interpoli$y[2:(length(interpoli$y) - 1)] # remove 1st & last (which are the existing values interpolated between)
        #     df_i[((intFromTo[j,1] + 1):(intFromTo[j,2] - 1)) , k] <- interpolivalues # place values in df
        #   } #close j loop
        # } # close k loop

        # saveRDS(object = df_isfi, file = paste0(saveloc,i))

        # rm(list = c("df_i", "interpolivalues", "interpoli", "n", "intFromTo",
        #             "tointerpol", "dfiInterpTo", "dfiInterpFrom", "dfiDInterpTo",
        #             "eddyYesterday", "eddyToday", "eddyNotNA",  "df_iDays", "j", "k"))
        gc()
        beep(1) #notify success
      } # close if !is.null

      # if (is.null(fishNearEddies)) {  #if there are NO overlaps, do this instead to maintain file format
      #   speed_average <- speed_radius <- track <- cyclonicAmp <- EdCentroidDist <- rep(NA, nrow(df_i))
      #   df_i <- cbind(df_i, speed_average, speed_radius, cyclonicAmp, EdCentroidDist)
      #   saveRDS(object = df_i, file = paste0(saveloc,i))
      #   rm(list = c("df_i", "counter", "EdCentroidDist",
      #               "speed_average", "speed_radius", "track", "cyclonicAmp",
      #               "thisFishRow", "thisEddyRow", "overlapToday", "ofhowmany",
      #               "sebDateSub", "sf_df_nona", "df_nona", "thisDate"))
      # } #close is.null
      # rm(fishNearEddies)
    } #close i loop
    df_i <- as.data.frame(df_i)
    attr(df_i, ".internal.selfref") <- NULL #remove weird hanging attribute
    setDT(df_i) # convert to data.table without copy
    AllDailies[df_i, on = c("Date", "fishID"), speed_average := i.speed_average]
    AllDailies[df_i, on = c("Date", "fishID"), speed_radius := i.speed_radius]
    AllDailies[df_i, on = c("Date", "fishID"), track := i.track]
    AllDailies[df_i, on = c("Date", "fishID"), cyclonicAmp := i.cyclonicAmp]
    AllDailies[df_i, on = c("Date", "fishID"), EdCentroidDist := i.EdCentroidDist]
  } else {# close if (!all(is.na(df_i$lat)))
    print("all new days missing latitude data, can't get external data, nothing to do")
  }
  # if all subset df_i$lat were NAs then nothing to process & already populated with NA
  setDF(AllDailies)
  AllDailies$EddySpeedAmp <- AllDailies$speed_average * AllDailies$cyclonicAmp # make combined metric for single plots
  saveRDS(object = AllDailies, file = paste0(loadloc, "AllDailies_Eddy.Rds"))
  rm(list = ls()) #remove all objects
  beep(8) #notify completion
  lapply(names(sessionInfo()$loadedOnly), require, character.only = TRUE)
  invisible(lapply(paste0('package:', names(sessionInfo()$otherPkgs)), detach, character.only = TRUE, unload = TRUE, force = TRUE))
  gc() #garbage collection, free up memory
} # close runchunk
