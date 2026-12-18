# Microscope Scale Layer (R) 1.0.0

Install the ZIP in PrimiGenius 1.2.7 and open **CLI Tools → Image Processing → Microscope Scale Layer (R)**. The built-in R container must be ready. The first launch builds four bundled packages in a private cache. No separate R installation is needed. Choose English or 中文 in the plugin header.

Select an example, then drag around the entire horizontal bar and label with a small margin. Scroll to zoom. Hold Space and drag to pan. Only strokes should appear on the checkerboard. Adjust the selection if the image background interferes.

- Leave both boxes unchecked to reuse the strokes without reading or retyping the value.
- To correct a label, keep the original bar and enter the complete replacement text including the unit.
- To rescale, enter the original and desired readings in μm. Changing 2000 to 1000 halves the distance between end marks.

Use input images with matching dimensions and calibration. Choose a separate output folder. JPEG, 8-bit PNG and single-page 8/16-bit TIFF are supported. Images are re-encoded. Keep originals for quantitative work and metadata. The host writes its own log and run state beside the images.

## 中文

在 PrimiGenius 1.2.7 中安装此 ZIP，从 **CLI 工具 → 图像处理** 打开插件。先确保软件内置 R 容器可用。首次打开会在插件缓存中安装随包附带的四个 R 包。右上角可切换中文。

选择示例，框入完整水平尺线、两端和文字，四周留少量空白。滚轮缩放，空格加拖动平移。棋盘格预览应只显示笔画。背景干扰明显时可缩小选区重试。

- 默认保留原文字和尺线的笔画，不依赖数字识别。
- 只纠正标注时，选择保留原尺线并输入包含单位的完整文字。请先核实标定。
- 调整长度时，填写原读数与目标读数。例如从 2000 调到 1000 时，两端间距减半。

输入图片必须与示例尺寸和实际标定相同。输出目录应独立，默认保留原文件名并拦截重名。支持 JPEG、8 位 PNG、单页 8 位和 16 位 TIFF。导出会重新编码，请保留原始图像和显微镜元数据。宿主会在输出目录写入任务日志和状态文件。

## Tests

The example and input images are in `Microscope Scale Layer-test-figure`. Try a selection near x=840, y=940, width=198, height=70. Use a separate folder outside the plugin for saved images.

The tests directory includes R image checks, JavaScript bridge and viewport checks, and a browser language fixture. Third-party source packages in vendor retain their own licenses.
