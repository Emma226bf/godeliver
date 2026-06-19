part of '../admin_dashboard_screen.dart';

extension _AdminMessagesTab on _AdminDashboardScreenState {
  Widget _buildMessagesView() {
    _messagesFuture ??= _fetchMessagesSafely();
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: _messagesFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(40),
              child: CircularProgressIndicator(),
            ),
          );
        }
        final _messages = snapshot.data ?? [];

        final filteredBySearch = _messageSearchQuery.isEmpty
            ? _messages
            : _messages
                  .where(
                    (m) =>
                        m['Nom'].toString().toLowerCase().contains(
                          _messageSearchQuery.toLowerCase(),
                        ) ||
                        m['Sujet'].toString().toLowerCase().contains(
                          _messageSearchQuery.toLowerCase(),
                        ),
                  )
                  .toList();

        final filteredMessages = _messageRoleFilter == 'Tous'
            ? filteredBySearch
            : filteredBySearch
                  .where((m) => m['role'] == _messageRoleFilter)
                  .toList();

        return Container(
          height: 800,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10),
            ],
          ),
          child: Row(
            children: [
              // ─── PANE GAUCHE (Liste des messages) ───
              Container(
                width: 350,
                decoration: const BoxDecoration(
                  border: Border(right: BorderSide(color: Color(0xFFE5E7EB))),
                ),
                child: Column(
                  children: [
                    // Filtres par Rôle
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: ['Tous', 'Acheteur', 'Vendeur', 'Livreur']
                              .map((role) {
                                final isSelected = _messageRoleFilter == role;
                                return Padding(
                                  padding: const EdgeInsets.only(right: 8),
                                  child: ChoiceChip(
                                    label: Text(role),
                                    selected: isSelected,
                                    onSelected: (val) {
                                      if (val) {
                                        _mutate(() {
                                          _messageRoleFilter = role;
                                          _selectedMessageIndex = 0;
                                        });
                                      }
                                    },
                                    selectedColor: const Color(
                                      0xFF2979FF,
                                    ).withValues(alpha: 0.15),
                                    labelStyle: TextStyle(
                                      color: isSelected
                                          ? const Color(0xFF2979FF)
                                          : Colors.grey.shade700,
                                      fontWeight: isSelected
                                          ? FontWeight.bold
                                          : FontWeight.normal,
                                    ),
                                    showCheckmark: false,
                                  ),
                                );
                              })
                              .toList(),
                        ),
                      ),
                    ),
                    // Search bar
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          Expanded(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF3F4F6),
                                borderRadius: BorderRadius.circular(24),
                              ),
                              child: TextField(
                                onChanged: (v) =>
                                    _mutate(() => _messageSearchQuery = v),
                                decoration: const InputDecoration(
                                  icon: Icon(
                                    Icons.search,
                                    color: _greyText,
                                    size: 20,
                                  ),
                                  hintText: 'Search email',
                                  border: InputBorder.none,
                                  hintStyle: TextStyle(
                                    color: _greyText,
                                    fontSize: 14,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: const Color(
                                0xFFECFCCB,
                              ), // Light green tint from image
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              Icons.filter_list,
                              color: Color(0xFF4D7C0F),
                              size: 20,
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Message List
                    Expanded(
                      child: ListView.separated(
                        itemCount: filteredMessages.length,
                        separatorBuilder: (context, index) =>
                            const Divider(height: 1, color: Color(0xFFF3F4F6)),
                        itemBuilder: (context, index) {
                          final msg = filteredMessages[index];
                          final msgIndexInAll = _messages.indexOf(msg);
                          final isSelected =
                              _selectedMessageIndex == msgIndexInAll;
                          // Background logic: Light green if unread or selected, based on the image
                          final bgColor = isSelected
                              ? const Color(0xFFF4FBF4)
                              : (msg['isRead'] == false
                                    ? const Color(0xFFFAFAFA)
                                    : Colors.white);

                          return GestureDetector(
                            onTap: () {
                              _mutate(() {
                                _selectedMessageIndex = _messages.indexOf(msg);
                                msg['isRead'] = true;
                              });
                            },
                            child: Container(
                              color: bgColor,
                              padding: const EdgeInsets.all(16),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  CircleAvatar(
                                    backgroundColor: msg['avatarColor'],
                                    radius: 20,
                                    child: msg['isInitials'] == true
                                        ? Text(
                                            msg['Nom'].substring(0, 2),
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 14,
                                            ),
                                          )
                                        : ClipRRect(
                                            borderRadius: BorderRadius.circular(
                                              20,
                                            ),
                                            child: Image.network(
                                              'https://i.pravatar.cc/150?u=${msg['Nom']}',
                                              fit: BoxFit.cover,
                                            ),
                                          ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Text(
                                              msg['Nom'],
                                              style: TextStyle(
                                                fontWeight: msg['isRead']
                                                    ? FontWeight.w500
                                                    : FontWeight.bold,
                                                fontSize: 14,
                                                color: _darkText,
                                              ),
                                            ),
                                            const SizedBox(width: 6),
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 6,
                                                    vertical: 2,
                                                  ),
                                              decoration: BoxDecoration(
                                                color: msg['role'] == 'Livreur'
                                                    ? const Color(0xFFE0F2FE)
                                                    : msg['role'] == 'Vendeur'
                                                    ? const Color(0xFFFEF3C7)
                                                    : const Color(0xFFECFCCB),
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                              ),
                                              child: Text(
                                                msg['role'] ?? '',
                                                style: TextStyle(
                                                  fontSize: 9,
                                                  fontWeight: FontWeight.w600,
                                                  color:
                                                      msg['role'] == 'Livreur'
                                                      ? const Color(0xFF0369A1)
                                                      : msg['role'] == 'Vendeur'
                                                      ? const Color(0xFF92400E)
                                                      : const Color(0xFF4D7C0F),
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 6),
                                            if (msg['tagColor'] != Colors.grey)
                                              Container(
                                                width: 12,
                                                height: 6,
                                                decoration: BoxDecoration(
                                                  color: msg['tagColor'],
                                                  borderRadius:
                                                      BorderRadius.circular(4),
                                                ),
                                              ),
                                            const Spacer(),
                                            Text(
                                              msg['Heure'],
                                              style: TextStyle(
                                                fontSize: 11,
                                                color: msg['isRead']
                                                    ? _greyText
                                                    : _darkText,
                                                fontWeight: msg['isRead']
                                                    ? FontWeight.normal
                                                    : FontWeight.w600,
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          msg['Sujet'],
                                          style: TextStyle(
                                            fontWeight: msg['isRead']
                                                ? FontWeight.w500
                                                : FontWeight.bold,
                                            fontSize: 13,
                                            color: _darkText,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          msg['Extrait'],
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: _greyText,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),

              // ─── PANE DROIT (Détail du message) ───
              if (_messages.isNotEmpty &&
                  _selectedMessageIndex >= 0 &&
                  _selectedMessageIndex < _messages.length)
                Expanded(
                  child: Column(
                    children: [
                      // Toolbar top
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 16,
                        ),
                        decoration: const BoxDecoration(
                          border: Border(
                            bottom: BorderSide(color: Color(0xFFF3F4F6)),
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.arrow_back,
                              color: _greyText,
                              size: 20,
                            ),
                            const SizedBox(width: 24),
                            const Icon(
                              Icons.archive_outlined,
                              color: _greyText,
                              size: 20,
                            ),
                            const SizedBox(width: 16),
                            const Icon(
                              Icons.delete_outline,
                              color: _greyText,
                              size: 20,
                            ),
                            const SizedBox(width: 16),
                            const Icon(
                              Icons.mark_email_unread_outlined,
                              color: _greyText,
                              size: 20,
                            ),
                            const Spacer(),
                            const Text(
                              '1 from 38',
                              style: TextStyle(color: _greyText, fontSize: 13),
                            ),
                            const SizedBox(width: 16),
                            const Icon(
                              Icons.chevron_left,
                              color: _greyText,
                              size: 22,
                            ),
                            const SizedBox(width: 8),
                            const Icon(
                              Icons.chevron_right,
                              color: _greyText,
                              size: 22,
                            ),
                          ],
                        ),
                      ),

                      // Message Content
                      Expanded(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.all(32),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Sender info
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  CircleAvatar(
                                    backgroundColor:
                                        _messages[_selectedMessageIndex]['avatarColor'],
                                    radius: 24,
                                    child:
                                        _messages[_selectedMessageIndex]['isInitials'] ==
                                            true
                                        ? Text(
                                            _messages[_selectedMessageIndex]['Nom']
                                                .substring(0, 2),
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 16,
                                            ),
                                          )
                                        : ClipRRect(
                                            borderRadius: BorderRadius.circular(
                                              24,
                                            ),
                                            child: Image.network(
                                              'https://i.pravatar.cc/150?u=${_messages[_selectedMessageIndex]['Nom']}',
                                              fit: BoxFit.cover,
                                            ),
                                          ),
                                  ),
                                  const SizedBox(width: 16),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          _messages[_selectedMessageIndex]['Nom'],
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 16,
                                            color: _darkText,
                                          ),
                                        ),
                                        Text(
                                          _messages[_selectedMessageIndex]['email'],
                                          style: const TextStyle(
                                            fontSize: 13,
                                            color: _greyText,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Text(
                                        '${_messages[_selectedMessageIndex]['date']} - ${_messages[_selectedMessageIndex]['Heure']}',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: _greyText,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      Row(
                                        children: [
                                          OutlinedButton.icon(
                                            onPressed: () {},
                                            icon: const Icon(
                                              Icons.reply,
                                              size: 16,
                                              color: _darkText,
                                            ),
                                            label: const Text(
                                              'Reply',
                                              style: TextStyle(
                                                color: _darkText,
                                              ),
                                            ),
                                            style: OutlinedButton.styleFrom(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 12,
                                                    vertical: 8,
                                                  ),
                                              side: const BorderSide(
                                                color: Color(0xFFE5E7EB),
                                              ),
                                              shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          OutlinedButton.icon(
                                            onPressed: () {},
                                            icon: const Icon(
                                              Icons.forward,
                                              size: 16,
                                              color: _darkText,
                                            ),
                                            label: const Text(
                                              'Forward',
                                              style: TextStyle(
                                                color: _darkText,
                                              ),
                                            ),
                                            style: OutlinedButton.styleFrom(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 12,
                                                    vertical: 8,
                                                  ),
                                              side: const BorderSide(
                                                color: Color(0xFFE5E7EB),
                                              ),
                                              shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                              const SizedBox(height: 32),
                              // Subject
                              Text(
                                _messages[_selectedMessageIndex]['Sujet'],
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 20,
                                  color: _darkText,
                                ),
                              ),
                              const SizedBox(height: 24),
                              // Body
                              Text(
                                _messages[_selectedMessageIndex]['Message Complet'],
                                style: const TextStyle(
                                  fontSize: 15,
                                  height: 1.6,
                                  color: _darkText,
                                ),
                              ),
                              const SizedBox(height: 48),

                              // Reply Box
                              Container(
                                decoration: BoxDecoration(
                                  border: Border.all(
                                    color: const Color(0xFFE5E7EB),
                                  ),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    // Reply Header
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 16,
                                        vertical: 12,
                                      ),
                                      child: Row(
                                        children: [
                                          const Text(
                                            'To: ',
                                            style: TextStyle(
                                              color: _greyText,
                                              fontSize: 14,
                                            ),
                                          ),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                              vertical: 4,
                                            ),
                                            decoration: BoxDecoration(
                                              color: const Color(0xFFF3F4F6),
                                              borderRadius:
                                                  BorderRadius.circular(16),
                                            ),
                                            child: Row(
                                              children: [
                                                Text(
                                                  _messages[_selectedMessageIndex]['Nom'],
                                                  style: const TextStyle(
                                                    fontSize: 13,
                                                    color: _darkText,
                                                    fontWeight: FontWeight.w500,
                                                  ),
                                                ),
                                                const SizedBox(width: 4),
                                                const Icon(
                                                  Icons.close,
                                                  size: 14,
                                                  color: _greyText,
                                                ),
                                              ],
                                            ),
                                          ),
                                          const Spacer(),
                                          const Text(
                                            'Cc',
                                            style: TextStyle(
                                              color: _greyText,
                                              fontSize: 13,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                          const SizedBox(width: 16),
                                          const Text(
                                            'Bcc',
                                            style: TextStyle(
                                              color: _greyText,
                                              fontSize: 13,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                          const SizedBox(width: 16),
                                          const Icon(
                                            Icons.open_in_full,
                                            color: _greyText,
                                            size: 16,
                                          ),
                                        ],
                                      ),
                                    ),
                                    const Divider(
                                      height: 1,
                                      color: Color(0xFFE5E7EB),
                                    ),
                                    // Formatting toolbar
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 16,
                                        vertical: 8,
                                      ),
                                      child: Row(
                                        children: [
                                          const Icon(
                                            Icons.undo,
                                            color: _greyText,
                                            size: 18,
                                          ),
                                          const SizedBox(width: 12),
                                          const Icon(
                                            Icons.redo,
                                            color: _greyText,
                                            size: 18,
                                          ),
                                          const SizedBox(width: 16),
                                          const Text(
                                            'Sans Serif',
                                            style: TextStyle(
                                              color: _darkText,
                                              fontSize: 13,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                          const Icon(
                                            Icons.arrow_drop_down,
                                            color: _greyText,
                                            size: 18,
                                          ),
                                          const SizedBox(width: 16),
                                          const Icon(
                                            Icons.format_bold,
                                            color: _darkText,
                                            size: 18,
                                          ),
                                          const SizedBox(width: 12),
                                          const Icon(
                                            Icons.format_italic,
                                            color: _darkText,
                                            size: 18,
                                          ),
                                          const SizedBox(width: 12),
                                          const Icon(
                                            Icons.format_underlined,
                                            color: _darkText,
                                            size: 18,
                                          ),
                                          const SizedBox(width: 12),
                                          const Icon(
                                            Icons.format_color_text,
                                            color: _darkText,
                                            size: 18,
                                          ),
                                          const SizedBox(width: 16),
                                          const Icon(
                                            Icons.format_list_bulleted,
                                            color: _darkText,
                                            size: 18,
                                          ),
                                        ],
                                      ),
                                    ),
                                    const Divider(
                                      height: 1,
                                      color: Color(0xFFE5E7EB),
                                    ),
                                    // Text area
                                    Padding(
                                      padding: const EdgeInsets.all(16),
                                      child: TextField(
                                        controller: _adminReplyController,
                                        maxLines: 4,
                                        decoration: const InputDecoration(
                                          hintText: 'Type something...',
                                          hintStyle: TextStyle(
                                            color: _greyText,
                                            fontSize: 14,
                                          ),
                                          border: InputBorder.none,
                                        ),
                                      ),
                                    ),
                                    // Bottom actions
                                    Padding(
                                      padding: const EdgeInsets.all(16),
                                      child: Row(
                                        children: [
                                          GestureDetector(
                                            onTap: () {
                                              final senderId =
                                                  _messages[_selectedMessageIndex]['sender_id']
                                                      ?.toString() ??
                                                  '';
                                              if (senderId.isNotEmpty) {
                                                _sendAdminReply(senderId);
                                              } else {
                                                ScaffoldMessenger.of(
                                                  context,
                                                ).showSnackBar(
                                                  const SnackBar(
                                                    content: Text(
                                                      'Impossible de répondre (sender_id manquant)',
                                                    ),
                                                  ),
                                                );
                                              }
                                            },
                                            child: Container(
                                              decoration: BoxDecoration(
                                                color: const Color(
                                                  0xFF2DD4BF,
                                                ), // Teal matching image
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                              ),
                                              child: Row(
                                                children: [
                                                  const Padding(
                                                    padding:
                                                        EdgeInsets.symmetric(
                                                          horizontal: 16,
                                                          vertical: 12,
                                                        ),
                                                    child: Text(
                                                      'Send Message',
                                                      style: TextStyle(
                                                        color: Colors.white,
                                                        fontWeight:
                                                            FontWeight.bold,
                                                        fontSize: 14,
                                                      ),
                                                    ),
                                                  ),
                                                  Container(
                                                    width: 1,
                                                    height: 40,
                                                    color: Colors.white
                                                        .withValues(alpha: 0.3),
                                                  ),
                                                  const Padding(
                                                    padding:
                                                        EdgeInsets.symmetric(
                                                          horizontal: 8,
                                                        ),
                                                    child: Icon(
                                                      Icons.keyboard_arrow_down,
                                                      color: Colors.white,
                                                      size: 20,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                          const Spacer(),
                                          const Icon(
                                            Icons.delete_outline,
                                            color: _greyText,
                                            size: 20,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _sendAdminReply(String receiverId) async {
    final texte = _adminReplyController.text.trim();
    if (texte.isEmpty) return;

    try {
      await SupabaseService.sendMessage(
        content: texte,
        receiverId: receiverId,
        subject: 'Réponse du Support',
      );
      _adminReplyController.clear();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Message envoyé avec succès',
            style: TextStyle(color: Colors.white),
          ),
          backgroundColor: Colors.green,
        ),
      );
      // Recharger les messages
      _mutate(() {
        _messagesFuture = _fetchMessagesSafely();
      });
    } catch (e) {
      debugPrint('Error sending reply: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Erreur: $e',
            style: const TextStyle(color: Colors.white),
          ),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
}
