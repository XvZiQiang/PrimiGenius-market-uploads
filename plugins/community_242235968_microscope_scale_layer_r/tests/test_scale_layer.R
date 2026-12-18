# Run from the plugin directory with the bundled R packages.
request <- list(payload=list(op="health"))
source("scripts/scale_layer.R",encoding="UTF-8")
stopifnot(!is.null(result$r))
example <- "Microscope Scale Layer-test-figure/1.jpg"
p <- list(example=example,op="preview",roi=c(840,940,198,70),lang="en")
im <- readImage(example)
original <- makeLayer(im,p)
stopifnot(all(dim(original$alpha)==c(70,198)),mean(original$alpha==0)>.7)
stopifnot(any(original$alpha[19:35,60:140]>.5),sum(original$alpha[41,]>.5)>140)
p$replace_label <- TRUE
p$replacement_label <- "1000 μm"
changed <- makeLayer(im,p)
rowAt <- function(x,y) {
  v <- numeric(ncol(im))
  v[x$offset[1]+seq_len(ncol(x$alpha))] <- x$alpha[y-x$offset[2],]
  v
}
stopifnot(identical(rowAt(original,981),rowAt(changed,981)))
p$replace_label <- FALSE
p$new_scale_bar <- TRUE
p$source_reading <- 2000
p$target_reading <- 1000
short <- makeLayer(im,p)
stopifnot(short$scale$ratio==.5,short$scale$label=="1000 μm")
stopifnot(abs(sum(rowAt(short,981)>.5)-sum(rowAt(original,981)>.5)/2)<5)
p$source_reading <- 0
stopifnot(inherits(try(makeLayer(im,p),silent=TRUE),"try-error"))

# The rescaled line and label must move together near either image edge.
for (x in c(15,215,449)) {
  testImage <- array(0,c(120,550,3))
  testImage[80:86,x+0:82,] <- 1
  for (reading in c(100,10,20,50,100)) {
    q <- list(new_scale_bar=TRUE,source_reading=20,target_reading=reading,
              roi=c(x-10,55,102,45))
    item <- makeLayer(testImage,q)
    pixels <- overlay(testImage*0,item)[,,1]
    center <- function(m) mean(range(which(colSums(m>.01)>0)))
    labelCenter <- center(pixels[1:79,])
    barCenter <- center(pixels[80:86,])
    stopifnot(abs(labelCenter-barCenter)<=1,
              sum(pixels[83,]>.5)==round(83*reading/20))
  }
}

