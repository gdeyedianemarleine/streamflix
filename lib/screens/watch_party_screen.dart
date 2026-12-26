import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/responsive.dart';

class _PartyParticipant {
  final String name;
  final Color color;
  final bool isHost;

  const _PartyParticipant({
    required this.name,
    required this.color,
    this.isHost = false,
  });
}

class _ChatMessage {
  final String sender;
  final String text;
  final String time;
  final bool isMe;
  final Color color;

  const _ChatMessage({
    required this.sender,
    required this.text,
    required this.time,
    this.isMe = false,
    required this.color,
  });
}

class _FloatingReaction {
  final int id;
  final String emoji;
  final double leftFraction;

  const _FloatingReaction({
    required this.id,
    required this.emoji,
    required this.leftFraction,
  });
}

class WatchPartyScreen extends StatefulWidget {
  final String? initialTitle;

  const WatchPartyScreen({
    super.key,
    this.initialTitle,
  });

  @override
  State<WatchPartyScreen> createState() => _WatchPartyScreenState();
}

class _WatchPartyScreenState extends State<WatchPartyScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _chatScrollController = ScrollController();
  final Random _random = Random();

  String _roomCode = '';
  bool _isRoomActive = false;
  bool _isPlaying = true;
  double _syncProgress = 0.36;
  int _reactionSeq = 0;

  final List<_FloatingReaction> _floatingReactions = [];

  final List<_PartyParticipant> _participants = const [
    _PartyParticipant(name: 'Vous', color: AppTheme.primaryRed, isHost: true),
    _PartyParticipant(name: 'Camille', color: AppTheme.accentPurple),
    _PartyParticipant(name: 'Yanis', color: Color(0xFF06B6D4)),
    _PartyParticipant(name: 'Léa', color: AppTheme.success),
  ];

  final List<_ChatMessage> _messages = [
    const _ChatMessage(
      sender: 'Camille',
      text: 'Trop hâte de revoir ce passage en synchro !',
      time: '21:14',
      color: AppTheme.accentPurple,
    ),
    const _ChatMessage(
      sender: 'Yanis',
      text: 'Son et image nickel de mon côté 👌',
      time: '21:15',
      color: Color(0xFF06B6D4),
    ),
  ];

  static const List<String> _emojis = ['❤️', '🔥', '😂', '😮', '👏'];

  static const List<String> _mockReplies = [
    'Grave d’accord avec toi !',
    'Cette scène est incroyable 🔥',
    'Attends la suite dans 2 minutes 👀',
    'Meilleure soirée Watch Party !',
  ];

  String get _currentTitle =>
      (widget.initialTitle != null && widget.initialTitle!.trim().isNotEmpty)
          ? widget.initialTitle!.trim()
          : 'Soirée Cinéma WaveFlix';

  @override
  void initState() {
    super.initState();
    _roomCode = _generateRoomCode();
    _isRoomActive = true;
  }

  @override
  void dispose() {
    _messageController.dispose();
    _chatScrollController.dispose();
    super.dispose();
  }

  String _generateRoomCode() {
    final digits = 1000 + _random.nextInt(9000);
    return 'WF-$digits';
  }

  void _createNewRoom() {
    final newCode = _generateRoomCode();
    setState(() {
      _roomCode = newCode;
      _isRoomActive = true;
      _isPlaying = true;
    });
    Clipboard.setData(ClipboardData(text: newCode));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Salon $newCode créé et copié dans le presse-papiers.'),
      ),
    );
  }

  void _copyRoomCode() {
    Clipboard.setData(ClipboardData(text: _roomCode));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Code du salon $_roomCode copié !'),
      ),
    );
  }

  Future<void> _showJoinDialog() async {
    final controller = TextEditingController();
    final joinedCode = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: AppTheme.surface,
          title: const Text('Rejoindre un salon'),
          content: TextField(
            controller: controller,
            textCapitalization: TextCapitalization.characters,
            decoration: const InputDecoration(
              hintText: 'Ex : WF-4821',
              prefixIcon: Icon(Icons.key_rounded, color: AppTheme.textMuted),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Annuler'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: AppTheme.primaryRed,
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                final raw = controller.text.trim().toUpperCase();
                if (raw.isEmpty) return;
                Navigator.of(dialogContext).pop(raw);
              },
              child: const Text('Rejoindre'),
            ),
          ],
        );
      },
    );
    controller.dispose();

    if (joinedCode == null || !mounted) return;
    setState(() {
      _roomCode = joinedCode;
      _isRoomActive = true;
      _messages.add(
        _ChatMessage(
          sender: 'Système',
          text: 'Vous avez rejoint le salon $joinedCode.',
          time: _nowTime(),
          color: AppTheme.gold,
        ),
      );
    });
    _scrollToBottom();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Connecté au salon $joinedCode.')),
    );
  }

  String _nowTime() {
    final now = DateTime.now();
    final h = now.hour.toString().padLeft(2, '0');
    final m = now.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  void _sendMessage() {
    final text = _messageController.text.trim();
    if (text.isEmpty) return;

    _messageController.clear();
    setState(() {
      _messages.add(
        _ChatMessage(
          sender: 'Vous',
          text: text,
          time: _nowTime(),
          isMe: true,
          color: AppTheme.primaryRed,
        ),
      );
    });
    _scrollToBottom();

    // Instant mock reply for a lively party feel
    Future.delayed(const Duration(milliseconds: 900), () {
      if (!mounted) return;
      final responder = _participants[1 + _random.nextInt(_participants.length - 1)];
      final reply = _mockReplies[_random.nextInt(_mockReplies.length)];
      setState(() {
        _messages.add(
          _ChatMessage(
            sender: responder.name,
            text: reply,
            time: _nowTime(),
            color: responder.color,
          ),
        );
      });
      _scrollToBottom();
    });
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_chatScrollController.hasClients) return;
      _chatScrollController.animateTo(
        _chatScrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOut,
      );
    });
  }

  void _triggerReaction(String emoji) {
    final id = ++_reactionSeq;
    final left = 0.12 + _random.nextDouble() * 0.72;
    final reaction = _FloatingReaction(id: id, emoji: emoji, leftFraction: left);
    setState(() {
      _floatingReactions.add(reaction);
    });
    Timer(const Duration(milliseconds: 1600), () {
      if (!mounted) return;
      setState(() {
        _floatingReactions.removeWhere((r) => r.id == id);
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final horizontalPad = Responsive.horizontalPadding(context);

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('Regarder ensemble'),
        actions: [
          TextButton.icon(
            onPressed: _showJoinDialog,
            icon: const Icon(Icons.login_rounded, size: 18),
            label: const Text('Rejoindre'),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: Stack(
        children: [
          Column(
            children: [
              Expanded(
                child: ListView(
                  controller: _chatScrollController,
                  padding: EdgeInsets.fromLTRB(
                    horizontalPad,
                    12,
                    horizontalPad,
                    16,
                  ),
                  children: [
                    _buildRoomHeaderCard(),
                    const SizedBox(height: 14),
                    _buildPlaybackSyncCard(),
                    const SizedBox(height: 14),
                    _buildParticipantsRow(),
                    const SizedBox(height: 18),
                    const Text(
                      'Chat en direct',
                      style: TextStyle(
                        color: AppTheme.textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 10),
                    ..._messages.map(_buildChatBubble),
                    const SizedBox(height: 8),
                  ],
                ),
              ),
              _buildEmojiReactionBar(horizontalPad),
              _buildMessageComposer(horizontalPad),
            ],
          ),
          // Floating emoji reactions overlay
          ..._floatingReactions.map((reaction) {
            return Positioned(
              bottom: 120,
              left: MediaQuery.sizeOf(context).width * reaction.leftFraction,
              child: IgnorePointer(
                child: TweenAnimationBuilder<double>(
                  key: ValueKey(reaction.id),
                  tween: Tween(begin: 0.0, end: 1.0),
                  duration: const Duration(milliseconds: 1500),
                  curve: Curves.easeOut,
                  builder: (context, value, child) {
                    return Opacity(
                      opacity: (1.0 - value).clamp(0.0, 1.0),
                      child: Transform.translate(
                        offset: Offset(0, -180 * value),
                        child: Transform.scale(
                          scale: 0.9 + (value * 0.45),
                          child: child,
                        ),
                      ),
                    );
                  },
                  child: Text(
                    reaction.emoji,
                    style: const TextStyle(fontSize: 32),
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildRoomHeaderCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: _isRoomActive
                      ? AppTheme.success.withValues(alpha: 0.18)
                      : AppTheme.surfaceElevated,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.circle,
                      size: 8,
                      color: _isRoomActive ? AppTheme.success : AppTheme.textMuted,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      _isRoomActive ? 'Salon actif' : 'Inactif',
                      style: TextStyle(
                        color: _isRoomActive ? AppTheme.success : AppTheme.textMuted,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              InkWell(
                onTap: _copyRoomCode,
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppTheme.surfaceElevated,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _roomCode,
                        style: const TextStyle(
                          color: AppTheme.textPrimary,
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.8,
                        ),
                      ),
                      const SizedBox(width: 6),
                      const Icon(
                        Icons.copy_rounded,
                        size: 15,
                        color: AppTheme.textSecondary,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            _currentTitle,
            style: const TextStyle(
              color: AppTheme.textPrimary,
              fontSize: 19,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Partagez ce code avec vos amis pour regarder en parfaite synchronisation.',
            style: TextStyle(color: AppTheme.textSecondary, fontSize: 12.5),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: _createNewRoom,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppTheme.primaryRed,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(Icons.add_circle_outline_rounded, size: 18),
                  label: const Text('Créer un salon'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _showJoinDialog,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppTheme.textPrimary,
                    side: const BorderSide(color: AppTheme.divider),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(Icons.group_add_rounded, size: 18),
                  label: const Text('Entrer un code'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPlaybackSyncCard() {
    final totalMinutes = 128;
    final currentMinutes = (totalMinutes * _syncProgress).round();
    final remainingMinutes = totalMinutes - currentMinutes;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.divider),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppTheme.accentPurple.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.sync_rounded,
                  color: AppTheme.accentPurple,
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _isPlaying
                          ? 'Lecture synchronisée en cours'
                          : 'Lecture en pause pour tous',
                      style: const TextStyle(
                        color: AppTheme.textPrimary,
                        fontWeight: FontWeight.w700,
                        fontSize: 13.5,
                      ),
                    ),
                    Text(
                      '${currentMinutes} min écoulées • -$remainingMinutes min restantes',
                      style: const TextStyle(
                        color: AppTheme.textMuted,
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton.filledTonal(
                onPressed: () => setState(() => _isPlaying = !_isPlaying),
                style: IconButton.styleFrom(
                  backgroundColor: AppTheme.surfaceElevated,
                  foregroundColor: AppTheme.textPrimary,
                ),
                icon: Icon(
                  _isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                ),
              ),
            ],
          ),
          Slider(
            value: _syncProgress,
            activeColor: AppTheme.primaryRed,
            inactiveColor: AppTheme.surfaceElevated,
            onChanged: (value) => setState(() => _syncProgress = value),
          ),
        ],
      ),
    );
  }

  Widget _buildParticipantsRow() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Participants actifs (${_participants.length})',
          style: const TextStyle(
            color: AppTheme.textPrimary,
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 76,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: _participants.length,
            separatorBuilder: (_, __) => const SizedBox(width: 14),
            itemBuilder: (context, index) {
              final participant = _participants[index];
              return Column(
                children: [
                  Stack(
                    children: [
                      CircleAvatar(
                        radius: 24,
                        backgroundColor: participant.color.withValues(alpha: 0.25),
                        child: Text(
                          participant.name.substring(0, 1).toUpperCase(),
                          style: TextStyle(
                            color: participant.color,
                            fontWeight: FontWeight.w800,
                            fontSize: 18,
                          ),
                        ),
                      ),
                      if (participant.isHost)
                        Positioned(
                          right: 0,
                          bottom: 0,
                          child: Container(
                            padding: const EdgeInsets.all(2),
                            decoration: const BoxDecoration(
                              color: AppTheme.gold,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.star_rounded,
                              size: 11,
                              color: Colors.black,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    participant.name,
                    style: const TextStyle(
                      color: AppTheme.textSecondary,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildChatBubble(_ChatMessage message) {
    final isSystem = message.sender == 'Système';

    if (isSystem) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(
              color: AppTheme.surfaceElevated,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              message.text,
              style: const TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 11.5,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ),
      );
    }

    return Align(
      alignment: message.isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        constraints: const BoxConstraints(maxWidth: 300),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        decoration: BoxDecoration(
          color: message.isMe
              ? AppTheme.primaryRed.withValues(alpha: 0.24)
              : AppTheme.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: message.isMe
                ? AppTheme.primaryRed.withValues(alpha: 0.5)
                : AppTheme.divider,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  message.sender,
                  style: TextStyle(
                    color: message.color,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  message.time,
                  style: const TextStyle(
                    color: AppTheme.textMuted,
                    fontSize: 10,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 3),
            Text(
              message.text,
              style: const TextStyle(
                color: AppTheme.textPrimary,
                fontSize: 13.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmojiReactionBar(double horizontalPad) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: horizontalPad, vertical: 8),
      decoration: const BoxDecoration(
        color: AppTheme.surface,
        border: Border(top: BorderSide(color: AppTheme.divider)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: _emojis.map((emoji) {
          return InkWell(
            onTap: () => _triggerReaction(emoji),
            borderRadius: BorderRadius.circular(24),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: AppTheme.surfaceElevated,
                borderRadius: BorderRadius.circular(24),
              ),
              child: Text(emoji, style: const TextStyle(fontSize: 20)),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildMessageComposer(double horizontalPad) {
    return SafeArea(
      top: false,
      child: Container(
        padding: EdgeInsets.fromLTRB(horizontalPad, 8, horizontalPad, 10),
        color: AppTheme.surface,
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: _messageController,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => _sendMessage(),
                decoration: const InputDecoration(
                  hintText: 'Écrire un message au salon…',
                  isDense: true,
                ),
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filled(
              onPressed: _sendMessage,
              style: IconButton.styleFrom(
                backgroundColor: AppTheme.primaryRed,
                foregroundColor: Colors.white,
              ),
              icon: const Icon(Icons.send_rounded, size: 20),
            ),
          ],
        ),
      ),
    );
  }
}
