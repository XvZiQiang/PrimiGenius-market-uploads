# Both native task interfaces run the same R code. Paths come only from host mounts.
argv <- commandArgs(trailingOnly=TRUE)
named <- any(startsWith(argv,"payload="))
arg <- function(name,index) {
  if (!named) return(if (length(argv)>=index) argv[[index]] else NULL)
  prefix <- paste0(name,"=")
  found <- argv[startsWith(argv,prefix)]
  if (length(found)) substring(found[[1]],nchar(prefix)+1L) else NULL
}
encoded <- arg("payload",1L)
stopifnot(length(encoded)==1L,nchar(encoded)<=16384L,grepl("^([0-9a-f]{2})+$",encoded))
i <- seq.int(1L,nchar(encoded),2L)
txt <- rawToChar(as.raw(strtoi(substring(encoded,i,i+1L),16L)))
Encoding(txt) <- "UTF-8"

# Use a private, reusable library so updating the plugin cannot change other plugins.
lib <- file.path("/cache",paste0("lib-",getRversion(),"-",R.version$platform))
dir.create(lib,recursive=TRUE,showWarnings=FALSE)
.libPaths(c(lib,.libPaths()))
for (pkg in c("jsonlite","jpeg","png","tiff")) {
  if (!requireNamespace(pkg,lib.loc=lib,quietly=TRUE)) {
    archive <- list.files("/scripts/vendor",paste0("^",pkg,"_[^/]+\\.tar\\.gz$"),full.names=TRUE)
    stopifnot(length(archive)==1L)
    install.packages(archive,lib=lib,repos=NULL,type="source",quiet=TRUE)
    if (!requireNamespace(pkg,lib.loc=lib,quietly=TRUE)) stop("Cannot prepare R package ",pkg)
  }
}
p <- jsonlite::fromJSON(txt,simplifyVector=FALSE)
stopifnot(is.character(p$job),length(p$job)==1L,grepl("^[0-9a-f]{32}$",p$job),
          p$op %in% c("health","inspect","preview","view","run"))
p$example <- arg("example",2L)
p$input_dir <- arg("input_dir",3L)
p$output_dir <- "/workspace"
request <- list(payload=p)
sys.source("/scripts/scripts/scale_layer.R",envir=environment())
target <- if (p$op=="run") file.path("/cache",paste0("save-",p$job,".json")) else "/workspace/result.json"
if (p$op=="run") {
  old <- list.files("/cache","^save-[a-f0-9]{32}\\.json$",full.names=TRUE)
  unlink(old[which(as.numeric(difftime(Sys.time(),file.mtime(old),units="hours"))>1)])
}
jsonlite::write_json(result,target,auto_unbox=TRUE,digits=NA)

