import '../locator.dart';
import '../models/notificationModel.dart';
import '../services/generic/notificationsService.dart';
import '../services/push/push_router.dart';
import 'BaseViewModel.dart';

class NotificationsViewModel extends BaseViewModel {
  final NotificationsService _service = locator<NotificationsService>();
  final PushRouter _router = locator<PushRouter>();

  List<NotificationModel>? _notifications = [];

  /// Null when the first page could not be loaded
  List<NotificationModel>? get notifications => _notifications;

  int _page = 0;
  bool _hasNext = false;
  bool get hasNext => _hasNext;
  bool _loadingMore = false;

  /// Set when a later page failed, so the list offers a retry instead of
  /// requesting it again on every rebuild
  bool _loadMoreFailed = false;
  bool get loadMoreFailed => _loadMoreFailed;

  Future<void> fetchNotifications() async {
    setLoading();
    await _fetchFirstPage();
    setIdle();
  }

  Future<void> refresh() async {
    await _fetchFirstPage();
    reload();
  }

  Future<void> _fetchFirstPage() async {
    NotificationPage? _first = await _service.fetchPage(1);
    if (_first == null) {
      _notifications = null;
      return;
    }
    _notifications = _first.notifications;
    _hasNext = _first.hasNext;
    _loadMoreFailed = false;
    _page = 1;
  }

  Future<void> loadMore() async {
    if (_loadingMore || !_hasNext) return;
    _loadingMore = true;
    _loadMoreFailed = false;
    NotificationPage? _next = await _service.fetchPage(_page + 1);
    if (_next != null) {
      _notifications?.addAll(_next.notifications);
      _hasNext = _next.hasNext;
      _page++;
    } else {
      _loadMoreFailed = true;
    }
    _loadingMore = false;
    reload();
  }

  /// Marks the row read and opens the screen its push opens
  void open(NotificationModel notification) {
    if (notification.unread) {
      notification.unread = false;
      reload();
      _service.markRead(notification.id);
    }
    // Rows from before pushes carried a data map have nowhere to go
    if (PushRouter.targetFor(notification.data).route != '/notifs') {
      _router.open(notification.data);
    }
  }
}
