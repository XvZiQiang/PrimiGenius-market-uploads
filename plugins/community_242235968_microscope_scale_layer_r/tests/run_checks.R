# Run with the built-in R task interface after the first successful preview.
lib <- file.path("/cache",paste0("lib-",getRversion(),"-",R.version$platform))
.libPaths(c(lib,.libPaths()))
setwd("/scripts")
source("tests/test_scale_layer.R",encoding="UTF-8")
dir_in <- tempfile()
dir_out <- tempfile()
dir.create(dir_in)
dir.create(dir_out)
gray <- matrix(.8,nrow=330,ncol=560)
gray[277:280,335:515] <- .05
gray[269:289,c(335:338,512:515)] <- .05
gray[254:263,c(399:403,407:411,415:420)] <- .05
example_gray <- tempfile(fileext=".png")
png::writePNG(gray,example_gray)
png::writePNG(matrix(.5,330,560),file.path(dir_in,"gray.png"))
tiff::writeTIFF(matrix(.5,330,560),file.path(dir_in,"gray.tif"),bits.per.sample=16L)
job <- list(op="run",example=example_gray,roi=c(324,238,210,60),input_dir=dir_in,output_dir=dir_out)
stopifnot(main(job)$count==2L)
for (file in list.files(dir_out,full.names=TRUE)) {
  image <- readImage(file)
  stopifnot(dim(image)[3]==1L, image[278,400,1]<.15, abs(image[249,400,1]-.5)<.01)
  if (endsWith(file,".tif")) stopifnot(attr(image,"depth")==16L)
}
stopifnot(inherits(try(main(job),silent=TRUE),"try-error"))
job$overwrite <- TRUE
png::writePNG(matrix(.5,10,10),file.path(dir_in,"different.png"))
stopifnot(inherits(try(main(job),silent=TRUE),"try-error"))
cat("Scale layer checks passed\n")
