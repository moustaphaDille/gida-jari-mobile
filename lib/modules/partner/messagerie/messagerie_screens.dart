import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gida_jari_mobile/app/theme/app_colors.dart';
import 'package:gida_jari_mobile/core/network/api_exception.dart';
import 'package:gida_jari_mobile/features/partner/providers/partner_providers.dart';
import 'package:gida_jari_mobile/shared/widgets/partner_actions.dart';
import 'package:gida_jari_mobile/shared/widgets/partner_widgets.dart';

/// Liste des conversations (comme la page Messagerie du web).
class MessagerieListePage extends ConsumerStatefulWidget {
  const MessagerieListePage({super.key});

  @override
  ConsumerState<MessagerieListePage> createState() =>
      _MessagerieListePageState();
}

class _MessagerieListePageState extends ConsumerState<MessagerieListePage> {
  bool _loading = true;
  String? _error;
  String _moi = '';
  List<Map<String, dynamic>> _conversations = [];

  @override
  void initState() {
    super.initState();
    _charger();
  }

  Future<void> _charger() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      _moi = await monId(ref);
      final liste = await ref.read(messagerieServiceProvider).conversations();
      if (!mounted) return;
      setState(() {
        _conversations = liste;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = errorMessage(e);
        _loading = false;
      });
    }
  }

  /// L'interlocuteur : celui des deux participants qui n'est pas moi.
  Map<String, dynamic>? _autre(Map<String, dynamic> c) {
    final a = c['participantA'] as Map<String, dynamic>?;
    final b = c['participantB'] as Map<String, dynamic>?;
    return a?['id'] == _moi ? b : a;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F9FC),
      appBar: AppBar(
          title: const Text('Messagerie'),
          backgroundColor: Colors.white,
          elevation: 0),
      body: RefreshIndicator(
        onRefresh: _charger,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const PartnerPageHeader(
              titre: 'Messagerie',
              sousTitre:
                  'Échangez avec les clients, les fournisseurs et les prestataires.',
            ),
            if (_error != null)
              PartnerErrorBanner(message: _error!, onRetry: _charger),
            if (_loading)
              const Padding(
                  padding: EdgeInsets.all(40),
                  child: Center(child: CircularProgressIndicator()))
            else if (_conversations.isEmpty)
              const PartnerEmptyState(
                  message: 'Aucune conversation pour le moment.',
                  icon: Icons.chat_bubble_outline),
            for (final c in _conversations)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: PartnerCard(
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const CircleAvatar(
                      backgroundColor: Color(0xFFEAF0F8),
                      child: Icon(Icons.person_outline,
                          color: AppColors.primaryBlue),
                    ),
                    title: Text('${_autre(c)?['nom'] ?? 'Conversation'}',
                        style: const TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: Text('${(c['projet'] as Map?)?['titre'] ?? ''}'),
                    onTap: () => Navigator.of(context).push(MaterialPageRoute(
                      builder: (_) => ConversationScreen(
                        conversationId: '${c['id']}',
                        titre: '${_autre(c)?['nom'] ?? 'Conversation'}',
                      ),
                    )),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Une conversation : bulles des messages et saisie.
class ConversationScreen extends ConsumerStatefulWidget {
  const ConversationScreen(
      {super.key, required this.conversationId, required this.titre});

  final String conversationId;
  final String titre;

  @override
  ConsumerState<ConversationScreen> createState() => _ConversationScreenState();
}

class _ConversationScreenState extends ConsumerState<ConversationScreen> {
  final _texte = TextEditingController();
  bool _loading = true;
  bool _envoi = false;
  String? _error;
  String _moi = '';
  List<Map<String, dynamic>> _messages = [];

  @override
  void initState() {
    super.initState();
    _charger();
  }

  @override
  void dispose() {
    _texte.dispose();
    super.dispose();
  }

  Future<void> _charger() async {
    try {
      _moi = await monId(ref);
      final liste = await ref
          .read(messagerieServiceProvider)
          .messages(widget.conversationId);
      if (!mounted) return;
      setState(() {
        _messages = liste;
        _loading = false;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = errorMessage(e);
        _loading = false;
      });
    }
  }

  Future<void> _envoyer() async {
    final contenu = _texte.text.trim();
    if (contenu.isEmpty) return;
    setState(() => _envoi = true);
    try {
      await ref
          .read(messagerieServiceProvider)
          .envoyer(widget.conversationId, contenu);
      _texte.clear();
      await _charger();
    } catch (e) {
      if (mounted) afficherErreur(context, errorMessage(e));
    } finally {
      if (mounted) setState(() => _envoi = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F9FC),
      appBar: AppBar(
          title: Text(widget.titre),
          backgroundColor: Colors.white,
          elevation: 0),
      body: Column(
        children: [
          if (_error != null)
            PartnerErrorBanner(message: _error!, onRetry: _charger),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _messages.isEmpty
                    ? const PartnerEmptyState(
                        message: 'Dites bonjour pour commencer.',
                        icon: Icons.waving_hand_outlined)
                    : ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: _messages.length,
                        itemBuilder: (_, i) {
                          final m = _messages[i];
                          final mien = (m['expediteur'] as Map?)?['id'] == _moi;
                          return Align(
                            alignment: mien
                                ? Alignment.centerRight
                                : Alignment.centerLeft,
                            child: Container(
                              margin: const EdgeInsets.only(bottom: 8),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 10),
                              constraints: const BoxConstraints(maxWidth: 300),
                              decoration: BoxDecoration(
                                color:
                                    mien ? AppColors.primaryBlue : Colors.white,
                                borderRadius: BorderRadius.circular(14),
                                border: mien
                                    ? null
                                    : Border.all(
                                        color: const Color(0xFFE2E8F0)),
                              ),
                              child: Text('${m['contenu'] ?? ''}',
                                  style: TextStyle(
                                      color: mien
                                          ? Colors.white
                                          : AppColors.textPrimary)),
                            ),
                          );
                        },
                      ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _texte,
                      minLines: 1,
                      maxLines: 4,
                      decoration: InputDecoration(
                        hintText: 'Votre message',
                        filled: true,
                        fillColor: Colors.white,
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    onPressed: _envoi ? null : _envoyer,
                    icon: const Icon(Icons.send),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
