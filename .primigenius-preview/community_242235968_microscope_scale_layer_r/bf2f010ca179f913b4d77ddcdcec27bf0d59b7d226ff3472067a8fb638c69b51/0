(function(root) {
  'use strict';
  class ImageViewport {
    constructor() { this.width=1; this.height=1; this.imageWidth=1; this.imageHeight=1; this.scale=1; this.x=0; this.y=0; }
    get fitScale() { return Math.min(this.width/this.imageWidth,this.height/this.imageHeight); }
    get zoom() { return this.scale/this.fitScale; }
    setImage(width,height) { this.imageWidth=width; this.imageHeight=height; this.fit(); }
    fit() { this.scale=this.fitScale; this.x=(this.width-this.imageWidth*this.scale)/2; this.y=(this.height-this.imageHeight*this.scale)/2; }
    imagePoint(x,y) { return [(x-this.x)/this.scale,(y-this.y)/this.scale]; }
    screenPoint(x,y) { return [this.x+x*this.scale,this.y+y*this.scale]; }
    resize(width,height) {
      const center=this.imagePoint(this.width/2,this.height/2), zoom=this.zoom;
      this.width=Math.max(1,width); this.height=Math.max(1,height);
      this.scale=this.fitScale*zoom; this.x=this.width/2-center[0]*this.scale; this.y=this.height/2-center[1]*this.scale;
    }
    zoomAt(x,y,factor) {
      const point=this.imagePoint(x,y);
      this.scale=Math.max(this.fitScale,Math.min(this.fitScale*64,this.scale*factor));
      this.x=x-point[0]*this.scale; this.y=y-point[1]*this.scale;
      if (this.zoom<=1.00001) this.fit();
    }
    pan(dx,dy) { this.x+=dx; this.y+=dy; }
    focus(roi) {
      const [x,y,w,h]=roi;
      this.scale=Math.min(this.fitScale*64,Math.max(this.fitScale,Math.min(this.width/(w*1.3),this.height/(h*1.3))));
      this.x=this.width/2-(x+w/2)*this.scale; this.y=this.height/2-(y+h/2)*this.scale;
    }
    visibleRect() {
      const a=this.imagePoint(0,0),b=this.imagePoint(this.width,this.height);
      const x=Math.max(0,Math.floor(a[0])),y=Math.max(0,Math.floor(a[1]));
      const right=Math.min(this.imageWidth,Math.ceil(b[0])),bottom=Math.min(this.imageHeight,Math.ceil(b[1]));
      return [x,y,Math.max(0,right-x),Math.max(0,bottom-y)];
    }
  }
  if (typeof module==='object' && module.exports) module.exports=ImageViewport;
  else root.ImageViewport=ImageViewport;
})(typeof window==='object'?window:this);
