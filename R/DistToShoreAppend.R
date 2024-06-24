# Calculate & append distance of latlon points to global coastline
# Simon Dedman 2019.05.01

# library(compiler)
# cmpfun(DST)
# DST() # or DST(machine = "/media/Seagate/Work/")
DST <- function(machine = "/home/simon/Documents/Si Work/",
                loadlistcompare = TRUE) {

  # library(pbapply) #not currently used
  library(parallel)
  # library(snow) #used for parallel cluster for raster extract?
  library(beepr)
  # library(tidyverse) #used for what?
  library(sf) # sudo apt install libudunits2-dev
  # sudo apt install libgdal-dev
  #SpatialPoints is sp, will this load it?
  # library(ggspatial) #plotting only? remove?
  # library(lwgeom) #used in st_distance, not required in normal loop / orphaned?
  library(raster)
  # library(maptools) #not reqiped in normal loop?
  # data(wrld_simpl) #maptools
  # library(rgeos) #not reqiped in normal loop?
  # library(rasterVis) #levelplot, not used in typical loop
  library(data.table)
  options(error = function() beep(9))  # give warning noise if it fails
  # mycores <- detectCores() - 1

  # machine <- "/home/simon/Documents/Si Work/" #Nautilus
  # machine <- "/media/Seagate/Work/" #Poseidon
  loadloc = paste0(machine, "Blocklab/abft_diving/All_Daily/") #ensure trailing /slash
  # saveloc = paste0(machine, "Blocklab/abft_diving/6_DST_append/") #ensure trailing /slash
  # whichfiles <- ".Rds" # "5112003_L231-0194_L_D" #

  # https://stackoverflow.com/a/35564737/3975144
  # Create a raster template for rasterizing the polys. Set grid resolution with res (degrees)
  # r <- raster(xmn=-180, xmx=180, ymn=-90, ymx=90, res=0.5) #whole globe. 1deg: 512kb. 0.1deg = 49.5mb
  # r <- raster(xmn = -100, xmx = 40, ymn = 0, ymx = 65, res = 0.5) #NAtlantic subset 1deg: 512kb. 0.1deg = 49.5mb but distance() hangs
  # r2 <- rasterize(wrld_simpl, r, 1) #values 1 for land, NA for ocean
  # d <- distance(r2) # Calculate distance to nearest non-NA pixel i.e. land. 0.1 & 0.25 res hangs.
  # writeRaster(d, filename = paste0(machine, "Blocklab/MapData/DST_NAtl_05Deg"), format = "GTiff") #save object
  d <- raster(paste0(machine, "Blocklab/MapData/DST_NAtl_05Deg.tif")) #read it back in later.
  # levelplot(d/1000, # Plot. d/1000 = results units are km
  #           margin = FALSE,
  #           at = seq(0, maxValue(d)/1000, length = 100),
  #           colorkey = list(height = 0.6),
  #           main = 'Distance to coast')

  # rasterOptions(progress = 'text', timer = TRUE) #for progress bar in raster

  setwd(loadloc) #run all as chunk
  # loadlist <- list.files(pattern = whichfiles) #list files based on specified pattern above
  df_i <- readRDS("AllDailies_Lunar.Rds")
  df_i$DistanceToShoreKm <- as.numeric(rep(NA, nrow(df_i))) #create blank container vec
  AllDailies <- df_i # for later if loadlistcompare=F else overwritten
  setDT(AllDailies) # convert to data.table without copy

  #loadlist comparison chunk####
  if (loadlistcompare) {
    savetarget <- readRDS("AllDailies_DST.Rds")
    savelist <- paste0(savetarget$fishID, "_", savetarget$Date) #list files based on specified pattern above
    loadlist <- paste0(df_i$fishID, "_", df_i$Date) #list files based on specified pattern above
    difflist <- which(!loadlist %in% savelist)

    if (length(difflist) == 0) { # if there are no differences, left join existing DST, to updated (typically) Lunar. save, clean, close
      library(dplyr)
      library(magrittr)
      savetarget %<>% dplyr::select(Date, fishID, DistanceToShoreKm) # remove extra cols
      df_i %<>%
        select(-DistanceToShoreKm) %>% # remove NA column first
        left_join(savetarget) # Joining, by = c("Date", "fishID")
      saveRDS(object = df_i, file = paste0(loadloc, "AllDailies_DST.Rds"))
      rm(list = ls()) #remove all objects
      beep(8) #notify completion
      stop("Success: DST file already existed; data were joined successfully")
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
      AllDailies[savetarget, on = c("Date", "fishID"), DistanceToShoreKm := i.DistanceToShoreKm]
      print(paste0(length(difflist), " fishID days present in new AllDailies & not present in old"))
      AllDailies <<- df_i # save updated full object for later
      df_i <- df_i[difflist,] # subset df_i to fishIDdays present in new AllDailies & not present in old
      rm("loadlist", "savelist", "difflist")
    } # close if (length(difflist) != 0)
  } # close loadlistcompare

  # arrange df for calcs####
  df_i <- df_i[order(-df_i[,"lat"]),] # order df_i by lat
  lastgood <- match(NA, df_i$lat) - 1 #first row with NA, minus 1 = last row of values (only do latlon rows w/ data)

  if (!lastgood == 0) { # if lastgood = 0 then all lats are NA so nothing to be done
    #compare distances calc####
    # https://gis.stackexchange.com/questions/279079/extracting-value-of-raster-with-coordinates-using-r
    xysp <- SpatialPoints(df_i[(1:lastgood), c("lon","lat")])
    # beginCluster(n = mycores)
    DSTtmp <- raster::extract(d, xysp, sp = T) # tidyverse_conflicts() ✖ tidyr::extract() masks raster::extract()
    df_i[(1:lastgood),"DistanceToShoreKm"] <- (DSTtmp$DST_NAtl_05Deg)/1000
    # endCluster()
    df_i <- df_i[order(df_i[,"Index"]),] #reorder by index
    df_i <- as.data.frame(df_i)
    setDT(df_i) # convert to data.table without copy
    AllDailies[df_i, on = c("Date", "fishID"), DistanceToShoreKm := i.DistanceToShoreKm]
  } else {# close if (!all(is.na(df_i$lat)))
    print("all new days missing latitude data, can't get external data, nothing to do")
  }
  setDF(AllDailies)
  saveRDS(object = AllDailies, file = paste0(loadloc, "AllDailies_DST.Rds"))
  rm(list = ls()) #remove all objects
  beep(8) #notify completion
  lapply(names(sessionInfo()$loadedOnly), require, character.only = TRUE)
  invisible(lapply(paste0('package:', names(sessionInfo()$otherPkgs)), detach, character.only = TRUE, unload = TRUE, force = TRUE))
  gc() #garbage collection, free up memory
} # close function
