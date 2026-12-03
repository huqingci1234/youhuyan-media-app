class M3uPlaylist {
  const M3uPlaylist({
    required this.title,
    required this.channels,
  });

  final String title;
  final List<M3uChannel> channels;

  int get channelCount => channels.length;

  /// Groups are display metadata only; no logo or stream URL is fetched.
  Map<String, List<M3uChannel>> get groupedChannels {
    final grouped = <String, List<M3uChannel>>{};
    for (final channel in channels) {
      final group = channel.groupTitle?.trim().isNotEmpty == true
          ? channel.groupTitle!.trim()
          : '未分组';
      grouped.putIfAbsent(group, () => <M3uChannel>[]).add(channel);
    }
    return Map.unmodifiable({
      for (final entry in grouped.entries)
        entry.key: List<M3uChannel>.unmodifiable(entry.value),
    });
  }
}

class M3uChannel {
  const M3uChannel({
    required this.name,
    required this.url,
    this.durationSeconds,
    this.tvgId,
    this.tvgName,
    this.logoUrl,
    this.groupTitle,
  });

  final String name;
  final String url;
  final int? durationSeconds;
  final String? tvgId;
  final String? tvgName;
  final String? logoUrl;
  final String? groupTitle;

  /// HTTP links are retained as inert playlist data, but are not secure.
  /// Playback/network code must apply its own HTTPS policy before use.
  bool get usesHttps => Uri.tryParse(url)?.scheme.toLowerCase() == 'https';
}
