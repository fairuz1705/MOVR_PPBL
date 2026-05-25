import 'package:flutter/material.dart';
import 'package:movr/services/profile_service.dart';
import 'profile_components.dart';
import 'services/language_service.dart';

class PaymentMethodsPage extends StatefulWidget {
  const PaymentMethodsPage({super.key});

  @override
  State<PaymentMethodsPage> createState() => _PaymentMethodsPageState();
}

class _PaymentMethodsPageState extends State<PaymentMethodsPage> {
  final ProfileService _profileService = ProfileService();

  List<dynamic> _accounts = [];
  List<dynamic> _availableMethods = [];
  bool _isLoading = true;

  final Color bgColor = const Color(0xFFF9F8F5);
  final Color themeColor = const Color(0xFF63A2BB);

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final accounts = await _profileService.getPaymentAccounts();
      final methods = await _profileService.getPaymentMethods();
      if (mounted) {
        setState(() {
          _accounts = accounts;
          _availableMethods = methods;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint("Gagal mengambil data rekening: $e");
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _handleDelete(int accountId, String bankName, String accNumber) async {
    final messenger = ScaffoldMessenger.of(context);
    bool confirmDelete = await showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text(
              AppLocalizations.translate('delete_payment_method_title'),
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            content: Text(
              AppLocalizations.translate('delete_payment_confirm')
                  .replaceAll('{bank}', bankName)
                  .replaceAll('{number}', accNumber),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text(AppLocalizations.translate('cancel'), style: const TextStyle(color: Colors.black)),
              ),
              TextButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: Text(
                  AppLocalizations.translate('delete'),
                  style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        ) ??
        false;

    if (!confirmDelete) return;

    try {
      await _profileService.deletePaymentAccount(accountId);
      messenger.showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.translate('delete_payment_success')),
          backgroundColor: Colors.green,
        ),
      );
      _loadData();
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(
          content: Text("${AppLocalizations.translate('delete_payment_failed')}: $e"),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _showAddBottomSheet(String type) {
    // Filter methods based on type (bank or card)
    final filteredMethods = _availableMethods.where((m) {
      final jenis = (m['jenis'] ?? '').toString().toLowerCase();
      if (type == 'card') {
        return jenis == 'card' || jenis == 'kredit' || jenis == 'debit';
      } else {
        return jenis == 'bank' || jenis == 'transfer';
      }
    }).toList();

    if (filteredMethods.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("${AppLocalizations.translate('payment_not_available')} $type"),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    final TextEditingController numberController = TextEditingController();
    final TextEditingController nameController = TextEditingController();
    Map<String, dynamic>? selectedMethod = filteredMethods.first;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(30),
          topRight: Radius.circular(30),
        ),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (sheetCtx, setStateSheet) {
            return Padding(
              padding: EdgeInsets.only(
                left: 24,
                right: 24,
                top: 24,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          type == 'card' ? AppLocalizations.translate('add_new_card') : AppLocalizations.translate('add_new_bank'),
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: Colors.black87,
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () => Navigator.pop(sheetCtx),
                        ),
                      ],
                    ),
                    const Divider(),
                    const SizedBox(height: 16),

                    Text(
                      AppLocalizations.translate('select_provider_bank'),
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(15),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<Map<String, dynamic>>(
                          value: selectedMethod,
                          isExpanded: true,
                          items: filteredMethods.map((m) {
                            return DropdownMenuItem<Map<String, dynamic>>(
                              value: m as Map<String, dynamic>,
                              child: Text(m['metode'] ?? AppLocalizations.translate('select')),
                            );
                          }).toList(),
                          onChanged: (val) {
                            setStateSheet(() {
                              selectedMethod = val;
                            });
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    Text(
                      type == 'card' ? AppLocalizations.translate('card_number') : AppLocalizations.translate('account_number'),
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: numberController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        hintText: type == 'card' ? AppLocalizations.translate('card_number_placeholder') : AppLocalizations.translate('account_number_placeholder'),
                        filled: true,
                        fillColor: Colors.grey.shade100,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(15),
                          borderSide: BorderSide.none,
                        ),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      ),
                    ),
                    const SizedBox(height: 16),

                    Text(
                      type == 'card' ? AppLocalizations.translate('cardholder_name') : AppLocalizations.translate('account_owner_name'),
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: nameController,
                      textCapitalization: TextCapitalization.words,
                      decoration: InputDecoration(
                        hintText: AppLocalizations.translate('name_placeholder'),
                        filled: true,
                        fillColor: Colors.grey.shade100,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(15),
                          borderSide: BorderSide.none,
                        ),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      ),
                    ),
                    const SizedBox(height: 24),

                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        onPressed: () async {
                          final number = numberController.text.trim();
                          final name = nameController.text.trim();

                          final sheetMessenger = ScaffoldMessenger.of(sheetCtx);
                          final mainMessenger = ScaffoldMessenger.of(context);
                          final sheetNavigator = Navigator.of(sheetCtx);

                          if (number.isEmpty || name.isEmpty || selectedMethod == null) {
                            sheetMessenger.showSnackBar(
                              SnackBar(content: Text(AppLocalizations.translate('all_fields_required'))),
                            );
                            return;
                          }

                          try {
                            final int mId = int.parse(selectedMethod!['metode_id'].toString());
                            await _profileService.addPaymentAccount(
                              metodeId: mId,
                              nomorAkun: number,
                              namaAkun: name,
                            );

                            sheetNavigator.pop();

                            mainMessenger.showSnackBar(
                              SnackBar(
                                content: Text(AppLocalizations.translate('save_payment_success')),
                                backgroundColor: Colors.green,
                              ),
                            );
                            _loadData();
                          } catch (e) {
                            sheetMessenger.showSnackBar(
                              SnackBar(
                                content: Text("${AppLocalizations.translate('save_payment_failed')}: $e"),
                                backgroundColor: Colors.red,
                              ),
                            );
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: themeColor,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(25),
                          ),
                          elevation: 0,
                        ),
                        child: Text(
                          AppLocalizations.translate('save'),
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    // Filter saved accounts by type
    final cards = _accounts.where((acc) {
      final jenis = (acc['metode']?['jenis'] ?? '').toString().toLowerCase();
      return jenis == 'card' || jenis == 'kredit' || jenis == 'debit';
    }).toList();

    final banks = _accounts.where((acc) {
      final jenis = (acc['metode']?['jenis'] ?? '').toString().toLowerCase();
      return jenis == 'bank' || jenis == 'transfer';
    }).toList();

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: bgColor,
        elevation: 0,
        centerTitle: true,
        leading: Padding(
          padding: const EdgeInsets.only(left: 8.0),
          child: CircularIconButton(
            icon: Icons.arrow_back,
            onTap: () => Navigator.pop(context),
          ),
        ),
        title: Text(
          AppLocalizations.translate('card_bank_account'),
          style: const TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.w900,
            fontSize: 20,
          ),
        ),
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator(color: themeColor))
          : SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 8),
                  
                  // --- KARTU KREDIT/DEBIT ---
                  _buildSectionTitle(AppLocalizations.translate('credit_debit_card')),
                  _buildCardGroup([
                    if (cards.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 24.0, horizontal: 16.0),
                        child: Center(
                          child: Text(
                            AppLocalizations.translate('no_cards_saved'),
                            style: TextStyle(color: Colors.grey.shade500, fontSize: 13),
                          ),
                        ),
                      )
                    else
                      ...List.generate(cards.length, (idx) {
                        final card = cards[idx];
                        final rawNum = card['nomor_akun'].toString();
                        final maskedNum = rawNum.length > 4 
                            ? "**** **** **** ${rawNum.substring(rawNum.length - 4)}" 
                            : rawNum;
                        return Column(
                          children: [
                            _buildPaymentItem(
                              icon: Icons.credit_card,
                              iconBgColor: themeColor.withValues(alpha: 0.1),
                              iconColor: themeColor,
                              title: card['metode']?['name'] ?? 'Kartu Kredit',
                              subtitle: card['nama_akun'],
                              trailingText: maskedNum,
                              actionWidget: _buildDeleteButton(() {
                                _handleDelete(
                                  int.parse(card['id'].toString()),
                                  card['metode']?['name'] ?? 'Kartu Kredit',
                                  maskedNum,
                                );
                              }),
                            ),
                            if (idx < cards.length - 1) const ProfileMenuDivider(),
                          ],
                        );
                      }),
                    const ProfileMenuDivider(),
                    _buildActionItem(
                      icon: Icons.credit_card,
                      title: AppLocalizations.translate('add_new_card'),
                      themeColor: themeColor,
                      onTap: () => _showAddBottomSheet('card'),
                    ),
                  ]),
                  const SizedBox(height: 32),

                  // --- REKENING BANK ---
                  _buildSectionTitle(AppLocalizations.translate('bank_account')),
                  _buildCardGroup([
                    if (banks.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 24.0, horizontal: 16.0),
                        child: Center(
                          child: Text(
                            AppLocalizations.translate('no_banks_saved'),
                            style: TextStyle(color: Colors.grey.shade500, fontSize: 13),
                          ),
                        ),
                      )
                    else
                      ...List.generate(banks.length, (idx) {
                        final bank = banks[idx];
                        final rawNum = bank['nomor_akun'].toString();
                        final maskedNum = rawNum.length > 4 
                            ? "${AppLocalizations.translate('payment_account')} ****${rawNum.substring(rawNum.length - 4)}" 
                            : "${AppLocalizations.translate('payment_account')} $rawNum";
                        final methodLogo = bank['metode']?['name'] ?? 'Bank';

                        return Column(
                          children: [
                            _buildPaymentItem(
                              customIcon: _buildBankLogo(methodLogo, Colors.blue.shade800),
                              title: bank['metode']?['name'] ?? 'Rekening Bank',
                              subtitle: bank['nama_akun'],
                              trailingText: maskedNum,
                              actionWidget: _buildDeleteButton(() {
                                _handleDelete(
                                  int.parse(bank['id'].toString()),
                                  bank['metode']?['name'] ?? 'Rekening Bank',
                                  maskedNum,
                                );
                              }),
                            ),
                            if (idx < banks.length - 1) const ProfileMenuDivider(),
                          ],
                        );
                      }),
                    const ProfileMenuDivider(),
                    _buildActionItem(
                      icon: Icons.add_box_outlined,
                      title: AppLocalizations.translate('add_new_bank'),
                      themeColor: Colors.grey.shade600,
                      onTap: () => _showAddBottomSheet('bank'),
                    ),
                  ]),

                  const SizedBox(height: 40),
                ],
              ),
            ),
    );
  }

  // Helper untuk Judul Seksi (Warna abu-abu)
  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 12),
      child: Text(
        title,
        style: TextStyle(
          color: Colors.grey.shade700,
          fontSize: 14,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }

  // Helper untuk membungkus list menjadi card melengkung ala MOVR
  Widget _buildCardGroup(List<Widget> children) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(children: children),
    );
  }

  // Helper untuk item Bank/Kartu yang sudah tersimpan
  Widget _buildPaymentItem({
    IconData? icon,
    Color? iconBgColor,
    Color? iconColor,
    Widget? customIcon,
    required String title,
    String? subtitle,
    String? trailingText,
    Widget? actionWidget,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Icon Box
          customIcon ??
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: iconBgColor,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: iconColor, size: 24),
              ),
          const SizedBox(width: 16),

          // Title & Subtitle
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    color: Colors.black87,
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: Colors.grey.shade500,
                      fontSize: 12,
                    ),
                  ),
                ],
              ],
            ),
          ),

          // Trailing (Text like *2701, Action Button)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (trailingText != null)
                Text(
                  trailingText,
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                    color: Colors.grey.shade700,
                  ),
                ),
              if (actionWidget != null) ...[
                const SizedBox(width: 12),
                actionWidget,
              ],
            ],
          ),
        ],
      ),
    );
  }

  // Helper untuk Tombol Tambah (Action Item)
  Widget _buildActionItem({
    required IconData icon,
    required String title,
    required Color themeColor,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        child: Row(
          children: [
            Icon(icon, color: themeColor, size: 24),
            const SizedBox(width: 16),
            Text(
              title,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 15,
                color: Colors.black87,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Helper untuk tombol Hapus kotak kecil
  Widget _buildDeleteButton(VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(4),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          border: Border.all(color: Colors.red.shade300),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Text(
          AppLocalizations.translate('delete'),
          style: TextStyle(
            color: Colors.red.shade400,
            fontSize: 11,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  // Helper untuk membuat logo bank buatan (Text di dalam kotak warna)
  Widget _buildBankLogo(String text, Color color) {
    return Container(
      width: 40,
      height: 40,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text.toUpperCase(),
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w900,
          fontSize: 11,
          fontStyle: FontStyle.italic,
        ),
      ),
    );
  }
}
