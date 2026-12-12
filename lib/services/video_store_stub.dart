/// Web (Chrome önizleme): faýl ulgamy ýok; brauzeriň wagtlaýyn salgysy ulanylýar.
typedef VideoFile = ({String path, int size});

Future<Object> videosDir() async => Object();

Future<String> copyVideo(String srcPath, Object dir) async => srcPath;

Future<List<VideoFile>> listVideos(Object dir) async => const [];

Future<int> fileSize(String path) async => 0;

Future<void> remove(String path) async {}
