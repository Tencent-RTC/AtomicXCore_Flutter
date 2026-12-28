import 'dart:async';

import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/material.dart';

import '../../common/localization/app_localized.dart';
import '../../common/ui/example_page.dart';
import '../../common/ui/notice.dart';

class LiveListPage extends StatefulWidget {
  const LiveListPage({super.key, this.store});
  final LiveListStore? store;
  @override
  State<LiveListPage> createState() => _LiveListPageState();
}

class _LiveListPageState extends State<LiveListPage> {
  // The SDK mutates a shared list. An old page's fetch must finish before a new refresh.
  static Future<void>? _fetchInFlight;
  final scroll = ScrollController();
  List<LiveInfo> rooms = [];
  String cursor = '';
  bool loading = false;
  String? error;
  late final route = ModalRoute.of(context);
  bool get visible => mounted && route?.isCurrent == true;

  @override
  void initState() {
    super.initState();
    scroll.addListener(_loadNextPage);
    WidgetsBinding.instance.addPostFrameCallback((_) => fetchLiveList());
  }

  void _loadNextPage() {
    if (cursor.isNotEmpty &&
        error == null &&
        scroll.hasClients &&
        scroll.position.extentAfter < 240) {
      fetchLiveList(cursor: cursor);
    }
  }

  Future<void> fetchLiveList({String cursor = ''}) async {
    if (!visible || loading) return;
    setState(() {
      loading = true;
      error = null;
      this.cursor = cursor;
    });
    final l = context.l;
    final previous = _fetchInFlight;
    final done = Completer<void>();
    _fetchInFlight = done.future;
    try {
      if (previous != null) await previous;
      if (!visible) return;
      final store = widget.store ?? LiveListStore.shared;
      final result = await store.fetchLiveList(cursor: cursor, count: 20);
      if (!visible) return;
      if (!result.isSuccess) {
        error = l.liveListFetchFailed(
          result.errorCode,
          result.errorMessage ?? '',
        );
        return;
      }
      rooms = List.of(store.liveState.liveList.value);
      this.cursor = store.liveState.liveListCursor.value;
      if (cursor.isNotEmpty && this.cursor == cursor) {
        this.cursor = '';
        error = l.liveListCursorNotAdvanced;
      }
      if (cursor.isEmpty && scroll.hasClients) scroll.jumpTo(0);
    } catch (_) {
      if (visible) error = l.commonError;
    } finally {
      if (_fetchInFlight == done.future) _fetchInFlight = null;
      done.complete();
      if (mounted) {
        setState(() => loading = false);
        WidgetsBinding.instance.addPostFrameCallback((_) => _loadNextPage());
      }
    }
  }

  @override
  void dispose() {
    scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    return ExamplePage(
      title: l.homeLiveListTitle,
      actions: [
        IconButton(
          key: const Key('liveList.refresh'),
          tooltip: l.commonRefresh,
          onPressed: loading ? null : fetchLiveList,
          icon: const Icon(Icons.refresh),
        ),
      ],
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: fetchLiveList,
          child: ListView.separated(
            key: const Key('liveList.collection'),
            controller: scroll,
            physics: const AlwaysScrollableScrollPhysics(),
            itemCount: rooms.length + 1,
            separatorBuilder: (_, _) => const Divider(height: 1, indent: 16),
            itemBuilder: (_, index) {
              if (index == rooms.length) {
                return Padding(
                  padding: const EdgeInsets.all(24),
                  child: _buildListStatus(),
                );
              }
              final room = rooms[index], owner = room.liveOwner;
              final name = owner.userName.isEmpty
                  ? owner.userID
                  : owner.userName;
              return ListTile(
                key: ValueKey('liveList.room.${room.liveID}'),
                title: Text(
                  room.liveName.isEmpty ? l.liveListUntitled : room.liveName,
                ),
                subtitle: Text(
                  name.isEmpty
                      ? room.liveID
                      : l.liveListOwnerAndID(name, room.liveID),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildListStatus() {
    final l = context.l;
    if (loading) return Notice(l.liveListLoading, center: true);
    if (error != null) {
      return Column(
        children: [
          Notice(error!, error: true, center: true),
          TextButton(
            onPressed: () => fetchLiveList(cursor: cursor),
            child: Text(l.commonRetry),
          ),
        ],
      );
    }
    if (rooms.isEmpty) return Notice(l.liveListEmpty, center: true);
    return cursor.isEmpty
        ? Notice(l.liveListEndOfList, center: true)
        : const SizedBox.shrink();
  }
}
