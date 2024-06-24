# SSHappend
# incorporates multiyear and near-real-time; reuses same function
# append to existing data by latlon
# Simon Dedman 2022-01-31
# simondedman@gmail.com
# 2022-02-03 10:58:02 ------------------------------

# ToDo####
# generalise this script to other CMEMS databases with a switch() that takes
## one variable (e.g. SSH) and populates multiyearrange, splits the user data,
## then populates serviceid productid savefolder vars


# https://resources.marine.copernicus.eu/product-detail/SEALEVEL_GLO_PHY_L4_MY_008_047/DATA-ACCESS
#

# NetCDF file downloader section####
CMEMSdl <- function(
  x = NULL, # ensure no NAs
  datecol = "Date",
  latcol = "lat",
  loncol = "lon",
  savefolder = "/home/simon/Dropbox/Blocklab Monterey/Data/IrishTags/SSH-OpenDAP/", # end with trailing slash
  savefilenameroot = "SSH",
  mynrt = "my", # my or nrt
  serviceid = "SEALEVEL_GLO_PHY_L4_MY_008_047-TDS", # TDS or DGF?
  productid = "cmems_obs-sl_glo_phy-ssh_my_allsat-l4-duacs-0.25deg_P1D",
  vars = c("adt", "sla"),
  cmemsusername = "sdedman",
  cmemspassword = 'bxq1QJC-cqb@mvb5wgr'
) { # open function
  namedvars <- c(noquote(paste0(" --variable ", vars))) # " --variable adt --variable sla"
  namedvars <- paste(namedvars, collapse = '')
  mydf <- data.frame(scriptlines = rep(NA, nrow(x)))
  # should be an apply not a loop. But doesn't take long regardless.
  for (i in 1:nrow(x)) { # i <- 1
    mydf[i, 1] <- noquote(
      paste0(
        "motuclient --motu https://",
        mynrt,
        ".cmems-du.eu/motu-web/Motu --service-id ", # python -m not required, moteclient is standalone once installed
        serviceid,
        " --product-id ",
        productid,
        " --longitude-min ",
        x[i, loncol],
        " --longitude-max ",
        x[i, loncol],
        " --latitude-min ",
        x[i, latcol],
        " --latitude-max ",
        x[i, latcol],
        " --date-min \"",
        x[i, datecol],
        " 00:00:00\" --date-max \"", # need to wrap quotes around dates
        x[i, datecol],
        " 00:00:00\" ", # need to wrap quotes around dates
        namedvars, # whichvar
        " --out-dir \"",
        savefolder,
        "\" --out-name \"",
        savefilenameroot, i,
        ".nc\" --user ",
        cmemsusername,
        " --pwd \"",
        cmemspassword,
        "\"" # need to wrap single quotes around password
      ) # close paste0
    ) # close noquote
  } # close i loop
  write.csv(x = mydf,
            file = paste0(savefolder, savefilenameroot, "_scriptlist.csv"),
            row.names = FALSE)
} # close CMEMSdl function


# Now paste the csv block of scripts into your terminal####
# Wait for them all to download


CMEMScollate <- function(
  x = NULL, # ensure no NAs
  savefolder = "/home/simon/Dropbox/Blocklab Monterey/Data/IrishTags/SSH-OpenDAP/", # end with trailing slash
  savefilenameroot = "SSH",
  vars = c("adt", "sla")
) { # open CMEMScollate function
  library(ncdf4)
  mymat <- matrix(nrow = nrow(x),
                  ncol = length(vars))
  colnames(mymat) <- vars
  counter <- 1
  pb <- txtProgressBar(min = 1, max = nrow(x), style = 3) # create progress bar

  for (i in 1:nrow(x)) { # i <- 1
    if (!file.exists(paste0(savefolder, savefilenameroot, i, ".nc"))) {
      for (j in 1:length(vars)) { # j <- 1
        mymat[i, j] <- NA
      } # close j loop, vars within row
      next # jump to next i
    }
    ncin <- nc_open(paste0(savefolder, savefilenameroot, i, ".nc"))
    for (j in 1:length(vars)) { # j <- 1
      mymat[i, j] <- ncvar_get(ncin, vars[j])
    } # close j loop, vars within row
    nc_close(ncin)
    setTxtProgressBar(pb, i)
  } # close i loop, rows

  x <- cbind(x, mymat) # ad data to original df
  write.csv(x, # Save as CSV
            file = paste0(savefolder, savefilenameroot, "_DataAdded.csv"),
            row.names = FALSE)

  return(x) # return x
} # close CMEMScollate function


# Split dataset ####
multiyearrange <- c("1993-01-01", "2020-12-31")
adPre <- AllDailies[AllDailies$Date >= multiyearrange[1] & AllDailies$Date <= multiyearrange[2], ]
adPost <- AllDailies[AllDailies$Date > multiyearrange[2], ]

# Run download script function ####
CMEMSdl(x = adPre,
        savefolder = "/home/simon/Dropbox/Blocklab Monterey/Data/IrishTags/SSH-OpenDAP/Pre/", # end with trailing slash
        serviceid = "SEALEVEL_GLO_PHY_L4_MY_008_047-TDS", # TDS or DGF?
        productid = "cmems_obs-sl_glo_phy-ssh_my_allsat-l4-duacs-0.25deg_P1D")
CMEMSdl(x = adPost,
        savefolder = "/home/simon/Dropbox/Blocklab Monterey/Data/IrishTags/SSH-OpenDAP/Post/", # end with trailing slash
        mynrt = "nrt", # my or nrt
        serviceid = "SEALEVEL_GLO_PHY_L4_NRT_OBSERVATIONS_008_046-TDS", # TDS or DGF?
        productid = "dataset-duacs-nrt-global-merged-allsat-phy-l4")

# Now paste the csv block of scripts into your terminal####
# can do both at once in two terminal tabs
# Wait for them all to download

# Run collation function####
adPre <- CMEMScollate(x = adPre,
                          savefolder = "/home/simon/Dropbox/Blocklab Monterey/Data/IrishTags/SSH-OpenDAP/Pre/") # end with trailing slash
adPost <- CMEMScollate(x = adPost,
                       savefolder = "/home/simon/Dropbox/Blocklab Monterey/Data/IrishTags/SSH-OpenDAP/Post/") # end with trailing slash

# Stitch and join data####
adPre %<>% mutate(Date = as.Date(Date))
adPost %<>% mutate(Date = as.Date(Date))
sshall <- rbind(adPre, adPost)

AllDailies %<>%
  left_join(sshall %>% rename(ssh_sla = sla,
                              ssh_adt = adt),
            by = c("Date", "toppid"))
# Sea Level Anomaly, sla, The sea level anomaly is the sea surface height above mean sea surface; it is referenced to the [1993, 2012] period
# Absolute Dynamic Topography, adt, "sea_surface_height_above_geoid
