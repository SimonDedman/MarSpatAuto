# With ChlA pulled from ERDDAP
# append to existing data by lat+lon+time
# Simon Dedman 2019.05.16

# cmpfun(ChlA)
# ChlA() # or ChlA(machine = "/media/Seagate/Work/")
ChlA <- function(machine = "/home/simon/Documents/Si Work/",
                 loadlistcompare = TRUE) {

  library(R.utils)
  library(stringr)
  library(tidyverse)
  # library(zoo) #na.locf
  library(lubridate) # month(), others?
  library(dplyr)
  library(magrittr)
  # library(parallel) #makeCluster
  # library(snow) # parSapply
  # library(foreach)
  # library(doMC)
  # library(progress)
  library(beepr)
  library(data.table)
  # library(compiler)
  options(error = function() beep(9))  # give warning noise if it fails

  #Load everything####
  # machine <- "/home/simon/Documents/Si Work/" #Nautilus/Aquarius
  # machine <- "/media/Seagate/Work/" #Poseidon
  loadloc = paste0(machine, "Blocklab/abft_diving/All_Daily/") #ensure trailing /slash
  # saveloc = paste0(machine, "Blocklab/abft_diving/8_Chl_append/") #ensure trailing /slash
  # whichfiles <- ".Rds" # "5112003_L231-0194_L_D" #

  # mycores <- detectCores() - 1
  # mycores <- 8 #Nautilus
  # mycores <- 16 #Poseidon

  # rerddap & rerddapXtracto now both on CRAN
  # replace devtools lines with install.packages

  # https://coastwatch.pfeg.noaa.gov/projects/r/xyt-matchup.html#select-the-dataset-and-download-its-metadata
  # Function to check if pkgs are installed, install missing pkgs, and load all required pkgs.
  pkgTest <- function(x) {if (!require(x,character.only = TRUE)) {
    install.packages(x,dep = TRUE)
    if (!require(x,character.only = TRUE)) stop(x, " :Package not found")}}

  list.of.packages <- c("ncdf4", "parsedate", "devtools", "graphics", "maps", "mapdata") # create list of required packages
  pkges = installed.packages()[,"Package"] # create list of installed packages
  for (pk in list.of.packages) {pkgTest(pk)} # Install and load all required pkgs
  # check if devtools pkgs are install. Install missing pkgs.
  # if (!('rerddapXtracto' %in% pkges)) {devtools::install_github("rmendels/rerddapXtracto")} # 0.4.7 (0.4.8 fails?) now 1.0.0
  if (!('rerddapXtracto' %in% pkges)) {install.packages("rerddapXtracto")} # 0.4.7 (0.4.8 fails?) now 1.0.0
  # if (!('plotdap' %in% pkges)) {devtools::install_github('ropensci/plotdap')}
  # if (!('rerddap' %in% pkges)) {devtools::install_github("ropensci/rerddap")} # 0.6.5.92
  if (!('rerddap' %in% pkges)) {install.packages("rerddap")} # 0.6.5.92
  library(rerddap)
  library(rerddapXtracto)

  # Package setup####
  # dataset <- 'erdSW2018chla8day' # 1997-09-02T00:00:00Z, 2010-12-15T00:00:00Z
  # dataset <- 'erdMH1chla8day' # 2003-01-05T00:00:00Z, 2019-04-27T00:00:00Z
  urlbase <- "http://coastwatch.pfeg.noaa.gov/erddap/"
  # dataInfo <- rerddap::info(dataset, url = urlbase)
  # dataInfo

  # "5110022_D5615_NO10_L12D.Rds" last 63 datetime out of bounds, erddap stops at 2010-12-15
  # Is file 105/166. Go back through previous files (all files?) to create a list of those with dates >2003-01-05 and re-do those
  # I initially only did 'erdSW2018chla8day' # 1997-09-02T00:00:00Z, 2010-12-15T00:00:00Z
  # I want files with dates # 2003-01-05T00:00:00Z, 2019-04-27T00:00:00Z
  # Specifically 2003-01-05T00:00:00Z to 2010-12-15T00:00:00Z
  # 52:115

  parameter <- 'chlorophyll' # Chlorophyll Concentration, OCI Algorithm, mg m^-3
  xlen <- 0 #default is 0.1 or 0. ?
  ylen <- 0

  # natlantic <- read_sf(paste0(machine, "Blocklab/iccat_SSM_data/outputs/CroppedMap/Crop_Map.shp")) #don't need since gbm.basemap update
  # natlanticextents <- data.frame(lon = c(-95,35), #set manual extents to force the same map size each time
  #                                lat = c(10,65)) #tightened as display expands a buffer, data are -98W:36E & 8N:65N
  # extents <- sf::st_as_sf(natlanticextents, coords = c("lon","lat")) %>%
  #   sf::st_set_crs(4326) #using jlondon example, may be incorrect? Is N.Pac

  setwd(loadloc)
  # loadlist <- list.files(pattern = whichfiles) #list files based on specified pattern above
  # loadlist <- loadlist[67:166]

  # registerDoMC(cores = mycores)  #number of CPU cores. 4 laptop 8 pc. should be 8 & 16? Can do 2 threads per core.
  # pbTracker <- function(pb,i,loadlist,mycores) {if (which(loadlist %in% i) %% mycores == 0) {pb$tick()}} #doesn't work
  # # if i (numeric) divides exactly into mycores (remainder 0) call pb$tick
  # # on poseidon means tick every 15 Rds files. Do I want this?
  # pb <- progress_bar$new(
  #  format <- " progress [:bar] :percent eta: :eta",
  #  total <- length(loadlist) / mycores, clear = FALSE, width = 60)
  #
  # writeLines(c(""), paste0(saveloc, "log.txt"))
  # foreach(i = loadlist, .errorhandling = "pass", .verbose = TRUE) %dopar% {#parallel
  #   sink(paste0(saveloc, "log.txt"), append = TRUE)

  # Parallel problems: progress bar doesn't work, see
  # https://stackoverflow.com/questions/5423760/how-do-you-create-a-progress-bar-when-using-the-foreach-function-in-r
  # Ask there. Also crashes & failures are a lot of work to trace back to their
  # files and repeat

  # for (i in loadlist) { #sequential # i <- loadlist[1] # loadlist <- loadlist[12:128]
  # pbTracker(pb, i, loadlist, mycores)  #doesn't work
  # pb$tick
  df_i <- readRDS("AllDailies_DST.Rds")
  # print(paste0(which(loadlist == i), " of ", length(loadlist), "; adding ChlA data to ", i))

  # #if last df_i date is before first ERDDAP date, add NA col for ChlA, save, next
  # if (max(df_i$DateTimeUTCmin5) < "1997-09-02") {
  #   df_i$ChlA <- rep(NA, nrow(df_i)) # add NA chlA
  #   saveRDS(object = df_i, file = paste0(saveloc,i))
  #   next #skip to next i
  # }
  #
  # # Need to remove NAs
  # df_nona <- dplyr::select(df_i, lon, lat, Date, Index) %>% #subset to only xyt & index cols
  #   na.omit() # omit rows with NA values, downsample to days only
  #
  # # subset by date for databases: 1997-09-02 to 2003-01-04 erdSW2018chla8day, 2003-01-05 onwards erdMH1chla8day
  # df_nona_pre <- filter(df_nona, Date >= "1997-09-02" & Date < "2003-01-05") #erdSW2018chla8day
  # df_nona_post <- subset(df_nona, Date >= "2003-01-05") #erdMH1chla8day
  # if (nrow(df_nona_pre) == 0 & nrow(df_nona_post) == 0) { #Valid datetimes might have NA latlons resulting in no data for pre & post, still
  #   df_i$ChlA <- rep(NA, nrow(df_i)) # add NA chlA
  #   saveRDS(object = df_i, file = paste0(saveloc,i)) #save, thus ensuring columns are identical across files
  #   next #skip to next i
  # }

  # AllDailies Section
  df_i$ChlA <- as.numeric(rep(NA, nrow(df_i))) # add NA chlA
  AllDailies <- df_i # for later if loadlistcompare=F else overwritten
  setDT(AllDailies) # convert to data.table without copy

  #loadlist comparison chunk####
  if (loadlistcompare) {
    savetarget <- readRDS("AllDailies_ChlA.Rds")
    savelist <- paste0(savetarget$fishID, "_", savetarget$Date) #list files based on specified pattern above
    loadlist <- paste0(df_i$fishID, "_", df_i$Date) #list files based on specified pattern above
    difflist <- which(!loadlist %in% savelist)

    if (length(difflist) == 0) { # if there are no differences, left join existing Chl, to updated (typically) DST. save, clean, close
      library(dplyr)
      library(magrittr)
      savetarget %<>% dplyr::select(Date, fishID, ChlA) # remove extra cols
      df_i %<>%
        select(-ChlA) %>% # remove NA column first
        left_join(savetarget) # Joining, by = c("Date", "fishID")
      saveRDS(object = df_i, file = paste0(loadloc, "AllDailies_ChlA.Rds"))
      rm(list = ls()) #remove all objects
      beep(8) #notify completion
      stop("Success: ChlA file already existed; data were joined successfully")
      lapply(names(sessionInfo()$loadedOnly), require, character.only = TRUE)
      invisible(lapply(paste0('package:', names(sessionInfo()$otherPkgs)), detach, character.only = TRUE, unload = TRUE, force = TRUE))
      gc() #garbage collection, free up memory
    } # close if (length(difflist) == 0)

    if (length(difflist) != 0) { # if there are fishID days in (newer) DST & not in (older) Chl
      print(paste0(length(savelist[which(savelist %in% loadlist)]), " fishID days present in old AllDailies & also present in new AllDailies; merging in"))
      library(data.table)
      AllDailies <- df_i
      setDT(AllDailies) # convert to data.table without copy
      setDT(savetarget) # convert to data.table without copy
      AllDailies[savetarget, on = c("Date", "fishID"), ChlA := i.ChlA] # merge existing days
      print(paste0(length(difflist), " fishID days present in new AllDailies & not present in old"))
      AllDailies <<- df_i # save updated full object for later
      df_i <- df_i[difflist,] # subset df_i to fishIDdays present in new AllDailies & not present in old
      rm("loadlist", "savelist", "difflist")
    } # close if (length(difflist) != 0)
  } # close loadlistcompare

  if (!all(is.na(df_i$lat))) { # if not all lats (in subset df_i) are NA, i.e. there's something to be done
    df_i <- dplyr::arrange(df_i, Date)# order df_i by date
    # datestooearly <- which(df_i$Date < "1997-09-02") # AllDaily before data avilable
    datespre <- which(df_i$Date >= "1997-09-02" & df_i$Date < "2003-01-05" & !is.na(df_i$lat) & !is.na(df_i$lon))
    datespost <- which(df_i$Date >= "2003-01-05" &
                         !is.na(df_i$lat) &
                         !is.na(df_i$lon) &
                         df_i$lat <= 89.979164 & # ERDDAP datasets bounds -89.97918 89.979164
                         df_i$lat >= -89.97918) # ditto

    #DATA EXTRACTION####
    # parallel foreach with as many workers as you can spare
    # what happens with incomplete returns?
    ## build the resume/bruteforce code from thredds and put that in sapply/split/loop
    # if (nrow(df_nona_pre) != 0) {
    #   if (max(df_nona_pre$Date) < "1997-09-02") { #even if max df_i$datetime > 1997-09-02 they might be NAs
    #     df_i$ChlA <- rep(NA, nrow(df_i)) # add NA chlA
    #     saveRDS(object = df_i, file = paste0(saveloc,i))
    #     next #skip to next i
    #   }
    if (length(datespre) != 0) {
      dataset <- 'erdSW2018chla8day' # 1997-09-02T00:00:00Z, 2010-12-15T00:00:00Z
      dataInfo <- rerddap::info(dataset, url = urlbase)
      rerddap::cache_delete_all(force = TRUE) # if you encounter an error reading the nc file clear the rerrdap cache
      print(paste0("getting chl data for ", length(df_i[datespre, "lon"]$lon), " points pre-2003-01-05"))
      {chl_pre <- rxtracto(dataInfo, #46 minutes for 6922 lookups
                           parameter = parameter,
                           xcoord = df_i[datespre, "lon"]$lon, # without $lon class is "data.table" "data.frame" which breaks rxtracto https://github.com/rmendels/rerddapXtracto/issues/24
                           ycoord = df_i[datespre, "lat"]$lat,
                           tcoord = df_i[datespre, "Date"]$Date,
                           xlen = xlen, # default is already 0
                           ylen = ylen,
                           progress_bar = TRUE) # verbose = TRUE slows things down
        beep(8)} #notify completion
      df_i[datespre,"ChlA"] <- chl_pre$`mean chlorophyll` #add to df
    } #close datespre length check

    # if (nrow(df_nona_post) != 0) {
    if (length(datespost) != 0) {
      dataset <- 'erdMH1chla8day' # 2003-01-05T00:00:00Z, 2019-04-27T00:00:00Z
      dataInfo <- rerddap::info(dataset, url = urlbase)
      rerddap::cache_delete_all(force = TRUE) # if you encounter an error reading the nc file clear the rerrdap cache
      print(paste0("getting chl data for ", length(df_i[datespost, "lon"]$lon), " points post-2003-01-05"))
      {chl_post <- rxtracto(dataInfo,  # minutes for 31430 lookups
                            parameter = parameter,
                            xcoord = df_i[datespost,"lon"]$lon,
                            ycoord = df_i[datespost,"lat"]$lat,
                            tcoord = df_i[datespost,"Date"]$Date,
                            xlen = xlen,
                            ylen = ylen,
                            progress_bar = TRUE)
        beep(8)} #notify completion

      # how to split/combine based on nrows(df_nona_post)?
      df_i[datespost,"ChlA"] <- chl_post$`mean chlorophyll` #add to df
    } # close datespost length check
    # df_nona_post$ChlA <- chl_post$`mean chlorophyll` #add to df
    # df_nona_post$ChlA[is.nan(df_nona_post$ChlA)] <- NA # convert NaNs to NAs
    # } #close post if

    # if (nrow(df_nona_pre) == 0) df_nona <- df_nona_post # if pre is empty make post nona
    # if (nrow(df_nona_post) == 0) df_nona <- df_nona_pre # if post is empty make pre nona
    # if (nrow(df_nona_pre) != 0 & nrow(df_nona_post) != 0) df_nona <- rbind(df_nona_pre, df_nona_post) # if neither pre nor post are empty, rbind pre+post as nona
    #
    # # join back to df_i
    # df_i %<>% left_join(df_nona) #labelling unreqd if they're the same!  , by = c("Index" = "Index", "lat" = "lat", "lon" = "lon", "Date" = "Date")
    # df_i$ChlA <- na.locf(df_i$ChlA, na.rm = F)# interpolate between days. see bookmark copy last one format
    df_i$ChlA[is.nan(df_i$ChlA)] <- NA # convert NaNs to NAs
    df_i <- df_i[order(df_i[,"Index"]),] #reorder by index
    df_i <- as.data.frame(df_i)
    setDT(df_i) # convert to data.table without copy
    AllDailies[df_i, on = c("Date", "fishID"), ChlA := i.ChlA] # merge in processed data
  } else {# close if (!all(is.na(df_i$lat)))
    print("all new days missing latitude data, can't get external data, nothing to do")
  }
  setDF(AllDailies)
  saveRDS(object = AllDailies, file = paste0(loadloc, "AllDailies_ChlA.Rds"))
  print("saved, all done.")
  # #Map this####
  # library(sf) #only for mapping
  # library(ggspatial) #only for mapping
  # nodata <- subset(df_nona, is.na(df_nona$ChlA)) # Remove the locations where satellite chl is NA:
  # gooddata <- subset(df_nona, !is.na(df_nona$ChlA))
  # # gooddata$col <- rev(rainbow(10))[as.numeric(cut(gooddata$ChlA,breaks = 10))] #10 levels of ChlA equated to rainbow colours
  # # colbreaks <- cut(gooddata$ChlA,breaks = 10)
  # # gooddatasf <- sf::st_as_sf(gooddata, coords = c("lon","lat")) %>% sf::st_set_crs(4326)
  #
  # ggplot() +   #plot points coloured by ChlA value
  #   annotation_spatial(natlantic, fill = "grey", lwd = 0) + #layer_spatial trains scales, annotation_ doesnt
  #   layer_spatial(extents, size = 0) +
  #   geom_point(x = gooddata$lon, y = gooddata$lat, data = gooddata, size = 0.75, aes(color = ChlA)) +
  #   geom_point(x = nodata$lon, y = nodata$lat, data = nodata, size = 0.75, color = "red") +
  #   theme(legend.position = c(0.95, 0.15), legend.title = element_blank()) + #%dist (of middle? of legend box) from L to R, %dist from Bot to Top
  #   scale_x_continuous(breaks = seq(-180, 180, by = 10)) +
  #   ggtitle(paste0("Track: ", str_remove(i, ".Rds")),
  #           subtitle = "ChlorophyllA, Units: mg/m3 ")
  #
  # ggsave(filename = paste0(str_remove(i, ".Rds"), ".png"), plot = last_plot(),
  #        device = "png", path = paste0(saveloc, "TrackMapsChlA"), scale = 1,
  #        width = NA, height = NA, units = c("in", "cm", "mm"), dpi = 300, limitsize = TRUE)

  rm(list = ls()) #remove all objects
  beep(8) #notify completion
  lapply(names(sessionInfo()$loadedOnly), require, character.only = TRUE)
  # invisible(lapply(paste0('package:', names(sessionInfo()$otherPkgs)), detach, character.only = TRUE, unload = TRUE, force = TRUE))
  gc() #garbage collection, free up memory
} # close function
