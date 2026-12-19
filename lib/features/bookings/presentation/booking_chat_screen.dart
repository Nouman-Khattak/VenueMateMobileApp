import 'package:flutter/material.dart';
import 'package:flutter_platform_widgets/flutter_platform_widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:plan_karo_app/core/models/models.dart';
import 'package:plan_karo_app/core/providers/theme_provider.dart';
import 'package:plan_karo_app/core/repositories/booking_repository.dart';
import 'package:plan_karo_app/core/repositories/chat_repository.dart';
import 'package:plan_karo_app/core/theme/app_theme.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class BookingChatScreen extends ConsumerStatefulWidget {
  const BookingChatScreen({super.key, required this.bookingId});

  final String bookingId;

  @override
  ConsumerState<BookingChatScreen> createState() => _BookingChatScreenState();
}

class _BookingChatScreenState extends ConsumerState<BookingChatScreen> {
  final _messageController = TextEditingController();
  final _scrollController = ScrollController();
  final List<BookingChatMessage> _messages = [];

  String? _threadId;
  RealtimeChannel? _channel;
  bool _isLoading = true;
  bool _isSending = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  @override
  void dispose() {
    final channel = _channel;
    if (channel != null) {
      ref.read(chatRepositoryProvider).unsubscribe(channel);
    }
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _bootstrap() async {
    try {
      final chatRepo = ref.read(chatRepositoryProvider);
      final threadId = await chatRepo.getThreadIdForBooking(widget.bookingId);

      if (!mounted) return;

      if (threadId == null) {
        setState(() => _isLoading = false);
        return;
      }

      await _loadThread(threadId);
    } catch (error) {
      if (mounted) {
        setState(() {
          _error = error.toString();
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _loadThread(String threadId) async {
    final chatRepo = ref.read(chatRepositoryProvider);
    final messages = await chatRepo.getMessages(threadId);
    await chatRepo.markRead(threadId);

    _channel = chatRepo.subscribeToMessages(
      threadId: threadId,
      onMessage: (message) {
        if (!mounted) return;
        setState(() => _mergeMessage(message));
        _scrollToBottom();
        if (message.senderId != chatRepo.currentUser?.id) {
          chatRepo.markRead(threadId);
        }
      },
    );

    if (!mounted) return;
    setState(() {
      _threadId = threadId;
      _messages
        ..clear()
        ..addAll(_sortMessages(messages));
      _isLoading = false;
    });
    _scrollToBottom();
  }

  List<BookingChatMessage> _sortMessages(List<BookingChatMessage> messages) {
    return [...messages]
      ..sort((left, right) => left.createdAt.compareTo(right.createdAt));
  }

  void _mergeMessage(BookingChatMessage message) {
    final index = _messages.indexWhere((item) => item.id == message.id);
    if (index >= 0) {
      _messages[index] = message;
    } else {
      _messages.add(message);
    }
    _messages.sort((left, right) => left.createdAt.compareTo(right.createdAt));
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.minScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  Future<void> _startChat() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final threadId = await ref
          .read(chatRepositoryProvider)
          .startBookingChat(widget.bookingId);
      await _loadThread(threadId);
      ref.invalidate(myBookingProvider(widget.bookingId));
      ref.invalidate(myBookingsProvider);
    } catch (error) {
      if (mounted) {
        setState(() {
          _error = error.toString();
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _sendMessage() async {
    final body = _messageController.text.trim();
    if (body.isEmpty || _isSending) return;

    var threadId = _threadId;
    if (threadId == null) {
      await _startChat();
      threadId = _threadId;
    }

    if (threadId == null) return;

    setState(() {
      _isSending = true;
      _error = null;
    });

    try {
      await ref
          .read(chatRepositoryProvider)
          .sendMessage(threadId: threadId, body: body);
      _messageController.clear();
    } catch (error) {
      if (mounted) {
        setState(() => _error = error.toString());
      }
    } finally {
      if (mounted) {
        setState(() => _isSending = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bookingAsync = ref.watch(myBookingProvider(widget.bookingId));
    final themeMode = ref.watch(themeProvider);
    final isDark =
        themeMode == ThemeMode.dark ||
        (themeMode == ThemeMode.system &&
            MediaQuery.of(context).platformBrightness == Brightness.dark);

    return PlatformScaffold(
      appBar: PlatformAppBar(
        title: Text(
          'Hall Owner Chat',
          style: GoogleFonts.bodoniModa(
            fontWeight: FontWeight.bold,
            color: Theme.of(context).appBarTheme.foregroundColor,
          ),
        ),
        backgroundColor: Theme.of(context).appBarTheme.backgroundColor,
      ),
      body: bookingAsync.when(
        data: (booking) {
          if (booking == null) {
            return const Center(child: Text('Reservation not found.'));
          }

          return _buildBody(context, booking, isDark);
        },
        loading: () => const Center(child: PlatformCircularProgressIndicator()),
        error: (error, stack) => Center(child: Text('Error: $error')),
      ),
    );
  }

  Widget _buildBody(BuildContext context, Booking booking, bool isDark) {
    final primaryColor = isDark
        ? AppTheme.darkPrimaryColor
        : AppTheme.primaryColor;

    if (_isLoading) {
      return const Center(child: PlatformCircularProgressIndicator());
    }

    final canChat = booking.canStartChat || _threadId != null;

    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 14),
          decoration: BoxDecoration(
            color: isDark ? AppTheme.surfaceDark : Colors.white,
            border: Border(
              bottom: BorderSide(
                color: isDark ? Colors.white10 : const Color(0xFFE5E7EB),
              ),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                booking.hall?.venue?.name ?? 'Venue',
                style: GoogleFonts.bodoniModa(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : primaryColor,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '${booking.hall?.name ?? 'Hall'} • ${DateFormat('MMM d, yyyy').format(booking.date)} • ${booking.slot.toUpperCase()}',
                style: GoogleFonts.jost(
                  color: isDark ? Colors.grey[300] : Colors.grey[600],
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        if (_error != null)
          Container(
            width: double.infinity,
            margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.red.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(
              _error!.replaceAll('Exception: ', ''),
              style: const TextStyle(color: Colors.red),
            ),
          ),
        Expanded(
          child: !canChat
              ? _LockedChatState(isDark: isDark)
              : _messages.isEmpty
              ? _EmptyChatState(isDark: isDark, onStart: _startChat)
              : ListView.builder(
                  controller: _scrollController,
                  reverse: true,
                  padding: const EdgeInsets.all(20),
                  itemCount: _messages.length,
                  itemBuilder: (context, index) {
                    final message = _messages[_messages.length - 1 - index];
                    final isMine =
                        message.senderId ==
                        ref.read(chatRepositoryProvider).currentUser?.id;
                    return _MessageBubble(
                      message: message,
                      isMine: isMine,
                      isDark: isDark,
                    );
                  },
                ),
        ),
        _Composer(
          controller: _messageController,
          enabled: canChat,
          isSending: _isSending,
          onSend: _sendMessage,
          primaryColor: primaryColor,
          isDark: isDark,
        ),
      ],
    );
  }
}

class _LockedChatState extends StatelessWidget {
  const _LockedChatState({required this.isDark});

  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.lock_outline,
              size: 48,
              color: isDark ? Colors.grey[700] : Colors.grey[300],
            ),
            const SizedBox(height: 16),
            Text(
              'Chat unlocks after approval and payment proof upload.',
              textAlign: TextAlign.center,
              style: GoogleFonts.jost(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: isDark ? Colors.grey[300] : Colors.grey[700],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyChatState extends StatelessWidget {
  const _EmptyChatState({required this.isDark, required this.onStart});

  final bool isDark;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.forum_outlined,
              size: 52,
              color: isDark ? AppTheme.darkPrimaryColor : AppTheme.primaryColor,
            ),
            const SizedBox(height: 16),
            Text(
              'Start coordinating with the hall owner.',
              textAlign: TextAlign.center,
              style: GoogleFonts.jost(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: isDark ? Colors.white : Colors.black,
              ),
            ),
            const SizedBox(height: 20),
            PlatformElevatedButton(
              onPressed: onStart,
              child: const Text('Start Chat'),
            ),
          ],
        ),
      ),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({
    required this.message,
    required this.isMine,
    required this.isDark,
  });

  final BookingChatMessage message;
  final bool isMine;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final bubbleColor = isMine
        ? (isDark ? AppTheme.darkPrimaryColor : AppTheme.primaryColor)
        : (isDark ? AppTheme.surfaceDark : Colors.white);
    final textColor = isMine
        ? (isDark ? Colors.black : Colors.white)
        : (isDark ? Colors.white : Colors.black);

    return Align(
      alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.78,
        ),
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: bubbleColor,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(20),
            topRight: const Radius.circular(20),
            bottomLeft: Radius.circular(isMine ? 20 : 6),
            bottomRight: Radius.circular(isMine ? 6 : 20),
          ),
          border: Border.all(
            color: isMine
                ? Colors.transparent
                : (isDark ? Colors.white10 : const Color(0xFFE5E7EB)),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              message.body,
              style: GoogleFonts.jost(
                color: textColor,
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              DateFormat('MMM d • h:mm a').format(message.createdAt),
              style: TextStyle(
                color: textColor.withValues(alpha: 0.58),
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Composer extends StatelessWidget {
  const _Composer({
    required this.controller,
    required this.enabled,
    required this.isSending,
    required this.onSend,
    required this.primaryColor,
    required this.isDark,
  });

  final TextEditingController controller;
  final bool enabled;
  final bool isSending;
  final VoidCallback onSend;
  final Color primaryColor;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
        decoration: BoxDecoration(
          color: isDark ? AppTheme.surfaceDark : Colors.white,
          border: Border(
            top: BorderSide(
              color: isDark ? Colors.white10 : const Color(0xFFE5E7EB),
            ),
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: controller,
                enabled: enabled,
                minLines: 1,
                maxLines: 4,
                maxLength: 2000,
                decoration: InputDecoration(
                  hintText: enabled ? 'Write a message...' : 'Chat locked',
                  counterText: '',
                  filled: true,
                  fillColor: isDark ? Colors.black26 : const Color(0xFFF8FAFC),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(18),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            IconButton.filled(
              onPressed: enabled && !isSending ? onSend : null,
              style: IconButton.styleFrom(backgroundColor: primaryColor),
              icon: isSending
                  ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.send_rounded),
            ),
          ],
        ),
      ),
    );
  }
}
