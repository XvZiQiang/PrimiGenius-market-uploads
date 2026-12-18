# PrimiGenius WebApp task. Coordinates in the page are zero-based.
fail <- function(en, zh) {
  stop(structure(list(message=if (identical(request$payload$lang,"zh")) zh else en,
                      en=en,zh=zh,call=NULL),class=c("layer_error","error","condition")))
}

readImage <- function(path) {
  ext <- tolower(tools::file_ext(path))
  bits <- 8L
  if (ext %in% c("jpg","jpeg")) {
    im <- jpeg::readJPEG(path)
  } else if (ext=="png") {
    im <- png::readPNG(path,info=TRUE)
    bits <- attr(im,"info")$bit.depth
    if (bits>8) fail("Use an 8-bit PNG or 16-bit TIFF.","请选择 8 位 PNG 或 16 位 TIFF。")
  } else if (ext %in% c("tif","tiff")) {
    pages <- tiff::readTIFF(path,all=TRUE,info=TRUE)
    if (length(pages)!=1) fail("Choose a single-page TIFF.","请选择单页 TIFF。")
    im <- pages[[1]]
    bits <- attr(im,"bits.per.sample")[1]
    if (!length(bits) || !bits %in% c(8,16) || any(im<0 | im>1))
      fail("Use an 8 or 16-bit TIFF.","请选择 8 位或 16 位 TIFF。")
  } else fail("Use JPEG, PNG or TIFF.","请选择 JPEG、PNG 或 TIFF。")
  if (length(dim(im))==2L) dim(im) <- c(dim(im),1L)
  if (!dim(im)[3] %in% 1:4) fail("Unsupported color channels.","不支持此图像通道数。")
  attr(im,"depth") <- bits
  im
}
writeImage <- function(im,path) {
  ext <- tolower(tools::file_ext(path))
  tmp <- tempfile(".scale-",tmpdir=dirname(path),fileext=paste0(".",ext))
  on.exit(unlink(tmp))
  bits <- attr(im,"depth")
  if (dim(im)[3]==1) dim(im) <- dim(im)[1:2]
  if (ext %in% c("jpg","jpeg")) jpeg::writeJPEG(im,tmp,quality=1)
  else if (ext=="png") png::writePNG(im,tmp)
  else tiff::writeTIFF(im,tmp,bits.per.sample=bits,compression="LZW")
  if (!file.rename(tmp,path)) fail("Cannot save the image.","无法保存图片。")
}
urlPNG <- function(img,limit=1600) {
  h <- dim(img)[1]; w <- dim(img)[2]
  scale <- min(1,limit/max(h,w))
  if (scale<1) img <- img[round(seq(1,h,length.out=max(1,round(h*scale)))),
                         round(seq(1,w,length.out=max(1,round(w*scale)))),,drop=FALSE]
  if (dim(img)[3]==1L) dim(img) <- dim(img)[1:2]
  paste0("data:image/png;base64,",gsub("[\r\n]","",jsonlite::base64_enc(png::writePNG(img))))
}
rect <- function(v,img) {
  r <- as.integer(unlist(v))
  if (length(r)!=4 || anyNA(r) || min(r)<0 || min(r[3:4])<1 ||
      any(r[1:2]+r[3:4]>dim(img)[2:1])) fail("Reselect the scale bar.","请重新框选比例尺。")
  r
}
crop <- function(img,r) img[r[2]+seq_len(r[4]),r[1]+seq_len(r[3]),,drop=FALSE]

# Separable rolling max/min. Estimate both bright and dark local backgrounds.
extrema <- function(a,k,fun) {
  sweepAxis <- function(m) {
    z <- m
    for (j in seq_len(min(k,nrow(m)-1L))) {
      i <- seq_len(nrow(m)-j)
      z[i,] <- fun(z[i,],m[i+j,])
      z[i+j,] <- fun(z[i+j,],m[i,])
    }
    z
  }
  t(sweepAxis(t(sweepAxis(a))))
}
runs <- function(v) {
  z <- diff(c(FALSE,v,FALSE)*1L)
  cbind(which(z==1L),which(z== -1L)-1L)
}
strokes <- function(img) {
  h <- dim(img)[1]; w <- dim(img)[2]
  if (h<3 || w<12 || w*h>3000000) fail("Select a small area around the bar.","请紧贴尺线和文字框选。")
  rgb <- img[,,if (dim(img)[3]<3) c(1,1,1) else 1:3,drop=FALSE]
  gray <- rgb[,,1]*.299+rgb[,,2]*.587+rgb[,,3]*.114
  k <- min(40,max(3,round(.07*w)))
  best <- NULL; topScore <- 0
  for (pol in c(-1,1)) {
    a <- gray*pol
    bg <- extrema(extrema(a,k,pmin),k,pmax)
    d <- a-bg
    mask <- d>=max(10/255,.22*quantile(d,.98))
    for (y in 2:(h-1)) {
      span <- runs(mask[y,])
      for (i in seq_len(nrow(span))) {
        l <- span[i,1]; r <- span[i,2]; len <- r-l+1
        if (l==1 || r==w || len<max(12,.24*w)) next
        ix <- (l+floor(len*.1)):(r-floor(len*.1))
        bands <- runs(rowMeans(mask[,ix,drop=FALSE])>.82)
        band <- bands[bands[,1]<=y & bands[,2]>=y,,drop=FALSE]
        if (!nrow(band) || y!=band[1]) next
        u <- band[1]; b <- band[2]; thick <- b-u+1
        if (u==1 || b==h || thick>max(3,min(.26*h,.15*len))) next
        contrast <- median(d[u:b,ix])
        if (contrast<.04) next
        fg <- vapply(1:3,function(j) median(rgb[u:b,ix,j]),numeric(1))
        dist <- sqrt(Reduce("+",lapply(1:3,function(j) (rgb[,,j]-fg[j])^2))/3)
        ink <- d>contrast*.20 & dist<max(.05,contrast*.64)
        bar <- matrix(FALSE,h,w)
        bar[u:b,l:r] <- TRUE
        ticks <- 0
        for (edge in list(l:(l+thick), (r-thick):r)) {
          parts <- runs(rowMeans(ink[,edge,drop=FALSE])>.32)
          for (j in seq_len(nrow(parts))) {
            lo <- parts[j,1]; hi <- parts[j,2]
            if (lo<=b && hi>=u && hi-lo<max(9*thick,.3*len)) {
              bar[lo:hi,edge] <- TRUE
              if (hi-lo+1>thick*1.4) ticks <- ticks+1
            }
          }
        }
        # Only keep compact runs of text aligned near the line, excluding the backing panel.
        near <- ink & !bar
        near[,c(1:(l+thick),(r-thick):w)] <- FALSE
        near[u:b,] <- FALSE
        letters <- matrix(FALSE,h,w)
        rows <- runs(rowSums(near)>=max(2,.018*len))
        for (j in seq_len(nrow(rows))) {
          lo <- rows[j,1]; hi <- rows[j,2]
          if (min(abs(hi-u),abs(lo-b))>max(6,thick*3) || hi-lo<2 || hi-lo>.38*len) next
          cols <- which(colSums(near[lo:hi,,drop=FALSE])>0)
          if (length(cols)<.08*len || length(cols)>.93*len) next
          groups <- split(cols,cumsum(c(1,diff(cols)>max(4,hi-lo))))
          for (g in groups) if (min(abs(g-(l+r)/2))<.16*len && length(g)>.08*len)
            letters[lo:hi,g] <- near[lo:hi,g]
        }
        score <- len*(1+ticks+2*any(letters))*min(1,contrast/.16)
        if (score<=topScore) next
        alpha <- pmin(d/contrast,1)
        alpha[!ink] <- 0
        alpha[alpha>.87] <- 1
        topScore <- score
        best <- list(bar=alpha*bar,text=alpha*letters,fg=fg,l=l,r=r,u=u,b=b,thick=thick)
      }
    }
  }
  if (is.null(best)) fail("Select the entire bar with a small margin.","请框入完整尺线，两端留一点空隙。")
  best
}

labelMask <- function(label,height) {
  # Render at high resolution and crop to the actual glyph bounds.
  path <- tempfile(fileext=".png")
  on.exit(unlink(path))
  grDevices::png(path,width=96*(nchar(label)+2),height=160,bg="white",type="cairo")
  tryCatch({
    graphics::par(mar=rep(0,4),xaxs="i",yaxs="i")
    graphics::plot.new()
    graphics::text(.5,.5,label,cex=6,family="sans")
  },finally=grDevices::dev.off())
  z <- png::readPNG(path)
  if (length(dim(z))>2) z <- z[,,1]
  z <- 1-z
  where <- which(z>.01,arr.ind=TRUE)
  if (!nrow(where)) fail("Choose a readable label.","请填写有效文字。")
  z <- z[min(where[,1]):max(where[,1]),min(where[,2]):max(where[,2]),drop=FALSE]
  width <- max(1,round(ncol(z)*height/nrow(z)))
  resize <- function(m,n) {
    take <- function(offset) m[pmin(nrow(m),1+floor((seq_len(n)-offset)*nrow(m)/n)),,drop=FALSE]
    (take(.125)+take(.375)+take(.625)+take(.875))/4
  }
  t(resize(t(resize(z,height)),width))
}
makeLayer <- function(im,p) {
  if (isTRUE(p$replace_label) && isTRUE(p$new_scale_bar))
    fail("Choose one scale bar mode.","请选择一种比例尺模式。")
  box <- rect(p$roi,im)
  s <- strokes(crop(im,box))
  alpha <- s$bar+s$text
  offset <- box[1:2]
  meta <- list(mode="copy",foreground=round(255*s$fg))
  if (isTRUE(p$replace_label) || isTRUE(p$new_scale_bar)) {
    lengthPx <- s$r-s$l+1
    bar <- s$bar[,s$l:s$r,drop=FALSE]
    middle <- offset[1]+(s$l+s$r)/2
    label <- if (isTRUE(p$replace_label)) trimws(p$replacement_label) else ''
    meta$mode <- "replace_label"
    if (isTRUE(p$new_scale_bar)) {
      a <- p$source_reading; b <- p$target_reading
      if (!is.numeric(a) || !is.numeric(b) || length(a)!=1 || length(b)!=1 ||
          any(!is.finite(c(a,b))) || min(a,b)<=0 || !is.finite(b/a))
        fail("Enter two positive readings.","请填写两个正数读数。")
      meta$ratio <- b/a
      meta$mode <- "new_scale_bar"
      label <- paste(format(b,scientific=FALSE,trim=TRUE,digits=15),"\u03bcm")
      tick <- if (any(bar[-(s$u:s$b),]>0)) s$thick else 0
      len <- round((lengthPx-tick)*meta$ratio)+tick
      if (len<max(3,2*tick+1) || len>ncol(im)) fail("The new bar does not fit.","新尺线过短或超出图像范围。")
      bar <- matrix(0,nrow(bar),len)
      bar[s$u:s$b,] <- 1
      if (tick>0) {
        rows <- which(rowSums(s$bar)>0)
        bar[min(rows):max(rows),c(seq_len(tick),len+1-seq_len(tick))] <- 1
      }
    }
    if (length(label)!=1 || !nzchar(label) || nchar(label)>80 || grepl("[[:cntrl:]]",label))
      fail("Enter a label.","请填写文字。")
    meta$label <- label
    textRows <- which(rowSums(s$text)>0)
    textHeight <- if(length(textRows)) diff(range(textRows))+1 else max(10,round(lengthPx*.098),3*s$thick)
    txt <- labelMask(label,textHeight)
    row0 <- if (length(textRows)) min(textRows) else s$u-textHeight-max(2,round(s$thick*.6))
    if (ncol(txt)>ncol(im)) fail("Label too wide.","新文字太宽。")
    barRows <- which(rowSums(bar)>0)
    gap <- max(2,round(s$thick*.6))
    positions <- c(row0,min(barRows)-textHeight-gap,max(barRows)+gap+1)
    fits <- function(y) {
      if (offset[2]+y<1 || offset[2]+y+textHeight-1>nrow(im)) return(FALSE)
      if (ncol(txt)>=ncol(bar)-2*(s$thick+gap)) return(y>max(barRows) || y+textHeight<=min(barRows))
      y>s$b || y+textHeight<=s$u
    }
    row0 <- positions[vapply(positions,fits,logical(1))][1]
    if (is.na(row0)) fail("No room for the label.","没有足够空间放置文字。")
    start <- function(w) min(ncol(im)-w,max(0,round(middle-(w+1)/2)))
    if (isTRUE(p$new_scale_bar)) {
      # Keep one center even when the wider element hits an image edge.
      span <- max(ncol(bar),ncol(txt))
      origin <- start(span)
      bx <- origin + (span-ncol(bar)) %/% 2
      tx <- origin + (span-ncol(txt)) %/% 2
    } else {
      # Label-only corrections must not move the original bar.
      bx <- start(ncol(bar)); tx <- start(ncol(txt))
    }
    left <- min(bx,tx); top <- min(row0,1)
    width <- max(bx+ncol(bar),tx+ncol(txt))-left
    alpha <- matrix(0,max(nrow(bar),row0+textHeight-1)-top+1,width)
    alpha[seq_len(nrow(bar))-top+1,bx-left+seq_len(ncol(bar))] <- bar
    idx <- seq_len(nrow(txt))+row0-top
    cols <- tx-left+seq_len(ncol(txt))
    alpha[idx,cols] <- pmax(alpha[idx,cols],txt)
    offset <- c(left,offset[2]+top-1)
  }
  if (any(offset+dim(alpha)[2:1]>dim(im)[2:1])) fail("Layer too large.","图层超出边界。")
  layer <- array(rep(c(s$fg,1),each=length(alpha)),c(dim(alpha),4))
  layer[,,4] <- alpha
  list(layer=layer,alpha=alpha,ink=s$fg,offset=offset,scale=meta)
}
overlay <- function(im,x) {
  y <- x$offset[2]+seq_len(nrow(x$alpha)); z <- x$offset[1]+seq_len(ncol(x$alpha))
  nc <- dim(im)[3]; a <- x$alpha
  color <- if (nc<=2) sum(x$ink*c(.299,.587,.114)) else x$ink
  if (nc %in% c(2,4)) {
    out <- a+im[y,z,nc]*(1-a)
    im[y,z,nc] <- out
    a <- a/pmax(out,1e-10)
  }
  for (j in seq_along(color)) im[y,z,j] <- im[y,z,j]*(1-a)+a*color[j]
  im
}
main <- function(p) {
  if (p$op=="health") return(list(r=as.character(getRversion())))
  im <- readImage(p$example)
  if (p$op=="inspect") return(list(width=ncol(im),height=nrow(im),preview=urlPNG(im)))
  if (p$op=="view") {
    r <- rect(p$view,im)
    return(list(rect=r,preview=urlPNG(crop(im,r))))
  }
  x <- makeLayer(im,p)
  if (p$op=="preview") return(list(layer=urlPNG(x$layer,Inf),scale=x$scale))
  if (p$op!="run" || !dir.exists(p$input_dir) || !dir.exists(p$output_dir))
    fail("Choose both folders.","请选择输入和输出目录。")
  pathKey <- function(path) {
    key <- normalizePath(path,winslash="/",mustWork=TRUE)
    if (.Platform$OS.type=="windows") tolower(key) else key
  }
  src <- paste0(pathKey(p$input_dir),"/")
  dst <- paste0(pathKey(p$output_dir),"/")
  if (startsWith(src,dst) || startsWith(dst,src) || startsWith(pathKey(p$example),dst))
    fail("Choose a separate output folder.","请选择独立的输出目录。")
  files <- list.files(p$input_dir,pattern="\\.(jpe?g|png|tiff?)$",ignore.case=TRUE,full.names=TRUE)
  files <- files[!dir.exists(files)]
  if (!length(files)) fail("No JPEG, PNG or TIFF images found.","未找到 JPEG、PNG 或 TIFF 图片。")
  dest <- file.path(p$output_dir,basename(files))
  for (i in seq_along(files)) {
    nm <- basename(files[i])
    if (file.exists(dest[i]) && !isTRUE(p$overwrite)) fail(paste("File exists:",nm),paste("文件已存在",nm))
    if (any(dim(readImage(files[i]))[1:2]!=dim(im)[1:2])) fail(paste("Size mismatch:",nm),paste("图片尺寸不符",nm))
  }
  for (i in seq_along(files)) writeImage(overlay(readImage(files[i]),x),dest[i])
  list(count=length(files),output_dir=p$output_dir)
}
result <- tryCatch(main(request$payload),
  layer_error=function(e) list(status="error",message=e$message,message_en=e$en,message_zh=e$zh),
  error=function(e) list(status="error",message=conditionMessage(e)))

