/// Identifies an imported source format. Detection never executes remote code.
enum SourceFormat {
  tvBoxJson,
  macCmsApi,
  xtreamCodesApi,
  m3uPlaylist,
  pythonSpider,
  md5Descriptor,
  unknown;

  String get displayName => switch (this) {
    SourceFormat.tvBoxJson => 'TVBox / JSON 聚合配置',
    SourceFormat.macCmsApi => 'MacCMS / CMS JSON API',
    SourceFormat.xtreamCodesApi => 'Xtream Codes API',
    SourceFormat.m3uPlaylist => 'M3U / M3U8 播放列表',
    SourceFormat.pythonSpider => 'Python Spider（暂不执行）',
    SourceFormat.md5Descriptor => 'MD5 描述文件（待核验）',
    SourceFormat.unknown => '未知格式',
  };

  bool get isImportSupported => switch (this) {
    SourceFormat.tvBoxJson ||
    SourceFormat.macCmsApi ||
    SourceFormat.xtreamCodesApi ||
    SourceFormat.m3uPlaylist => true,
    SourceFormat.pythonSpider ||
    SourceFormat.md5Descriptor ||
    SourceFormat.unknown => false,
  };

  String get safetyNote => switch (this) {
    SourceFormat.pythonSpider => '检测到脚本类来源。仅识别格式，不下载、不执行远程 Python 代码。',
    SourceFormat.md5Descriptor => '检测到 MD5 描述类来源。需要先确认其规范与校验用途，不将 MD5 当作可信签名。',
    SourceFormat.unknown => '暂未识别该格式。不会自动执行内容或调用未知地址。',
    _ => '可导入元数据；实际请求仅访问用户明确添加且通过安全校验的接口。',
  };
}
