import 'package:flutter/material.dart';
import 'package:kk_thotix_m3aak/helper/debounce_helper.dart';
import 'package:kk_thotix_m3aak/utill/dimensions.dart';


class PaginatedListView extends StatefulWidget {
  final ScrollController? scrollController;
  final Function(int? offset) onPaginate;
  final int? totalSize;
  final int? offset;
  final int? limit;
  final Widget itemView;
  final bool enabledPagination;
  final bool reverse;
  const PaginatedListView({
    super.key, this.scrollController, required this.onPaginate, required this.totalSize,
    required this.offset, required this.itemView, this.enabledPagination = true, this.reverse = false, this.limit = 10,
  });

  @override
  State<PaginatedListView> createState() => _PaginatedListViewState();
}

class _PaginatedListViewState extends State<PaginatedListView> {
  int _offset = 1;
  bool _isLoading = false;

  final DebounceHelper debounce = DebounceHelper(milliseconds: 250);

  int get _effectiveLimit =>
      (widget.limit != null && widget.limit! > 0) ? widget.limit! : 10;

  bool get _hasMore {
    final total = widget.totalSize;
    if (total == null || total <= 0) return false;
    final int pageSize = (total / _effectiveLimit).ceil();
    return _offset < pageSize;
  }

  @override
  void initState() {
    super.initState();
    _offset = widget.offset ?? 1;
    widget.scrollController?.addListener(_onScroll);
  }

  @override
  void didUpdateWidget(covariant PaginatedListView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.scrollController != widget.scrollController) {
      oldWidget.scrollController?.removeListener(_onScroll);
      widget.scrollController?.addListener(_onScroll);
    }
    if (widget.offset != null && !_isLoading) {
      _offset = widget.offset!;
    }
  }

  @override
  void dispose() {
    widget.scrollController?.removeListener(_onScroll);
    debounce.dispose();
    super.dispose();
  }

  void _onScroll() {
    final ScrollController? sc = widget.scrollController;
    if (sc == null || !sc.hasClients) return;
    if (sc.position.pixels >= sc.position.maxScrollExtent - 200 &&
        !_isLoading &&
        widget.enabledPagination &&
        _hasMore) {
      if (mounted) {
        _paginate();
      }
    }
  }

  Future<void> _paginate() async {
    if (!mounted || _isLoading || !_hasMore) return;
    final int nextOffset = _offset + 1;
    setState(() {
      _isLoading = true;
    });
    try {
      await widget.onPaginate(nextOffset);
    } finally {
      if (mounted) {
        setState(() {
          if (widget.offset != null) {
            _offset = widget.offset!;
          } else {
            _offset = nextOffset;
          }
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.offset != null && !_isLoading) {
      _offset = widget.offset!;
    }

    return _OnNotificationListenerWidget(
      isEnabled: widget.scrollController == null,
      onNotification: (scrollNotification) {
        if (scrollNotification == null) return;
        if (scrollNotification.metrics.pixels >=
                scrollNotification.metrics.maxScrollExtent - 200 &&
            !_isLoading &&
            widget.enabledPagination &&
            _hasMore) {
          if (mounted) {
            debounce.run(_paginate);
          }
        }
      },
      child: Column(children: [
        widget.reverse ? const SizedBox() : widget.itemView,
        if (_isLoading)
          const Center(
            child: Padding(
              padding: EdgeInsets.all(Dimensions.paddingSizeSmall),
              child: CircularProgressIndicator(),
            ),
          ),
        widget.reverse ? widget.itemView : const SizedBox(),
      ]),
    );
  }
}

class _OnNotificationListenerWidget extends StatelessWidget {
  final bool isEnabled;
  final Widget child;
  final Function(ScrollNotification? scrollNotification) onNotification;
  const _OnNotificationListenerWidget({required this.isEnabled, required this.child, required this.onNotification});

  @override
  Widget build(BuildContext context) {
    return isEnabled ? NotificationListener<ScrollNotification>(
      onNotification: (scrollNotification) {
        onNotification(scrollNotification);

        return false;
      },
      child: child,
    ) : child;
  }
}
