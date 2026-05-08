import 'package:flutter/material.dart';
import '../services/permission_service.dart';
import '../services/sms_service.dart';
import '../services/call_log_service.dart';
import '../services/report_service.dart';
import '../models/sms_message.dart';
import '../models/call_log_entry.dart';
import 'permission_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  final SmsService _smsService = SmsService();
  final CallLogService _callLogService = CallLogService();
  final ReportService _reportService = ReportService();

  List<SmsMessage> _messages = [];
  List<CallLogEntry> _calls = [];
  final Set<String> _selectedSmsIds = {};
  final Set<String> _selectedCallIds = {};
  bool _isLoadingMessages = true;
  bool _isLoadingCalls = true;
  bool _isReporting = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    await Future.wait([_loadMessages(), _loadCalls()]);
  }

  Future<void> _loadMessages() async {
    setState(() => _isLoadingMessages = true);
    final messages = await _smsService.getRecentMessages();
    if (mounted) {
      setState(() {
        _messages = messages;
        _isLoadingMessages = false;
      });
    }
  }

  Future<void> _loadCalls() async {
    setState(() => _isLoadingCalls = true);
    final calls = await _callLogService.getRecentCalls();
    if (mounted) {
      setState(() {
        _calls = calls;
        _isLoadingCalls = false;
      });
    }
  }

  Future<void> _reportSpam({required bool isSms}) async {
    if (isSms && _selectedSmsIds.isEmpty) return;
    if (!isSms && _selectedCallIds.isEmpty) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isSms ? 'Report SMS as Spam?' : 'Report Call as Spam?'),
        content: Text(
          isSms
              ? 'Send report to 1909 for ${_selectedSmsIds.length} selected SMS message(s)?'
              : 'Send report to 1909 for ${_selectedCallIds.length} selected call(s)?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Report Spam'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    setState(() => _isReporting = true);

    int successCount = 0;
    int failCount = 0;

    if (isSms) {
      for (final id in _selectedSmsIds.toList()) {
        final msg = _messages.firstWhere((m) => m.id == id);
        final ok = await _reportService.reportSmsAsSpam(msg.address);
        if (ok) {
          successCount++;
        } else {
          failCount++;
        }
      }
    } else {
      for (final id in _selectedCallIds.toList()) {
        final call = _calls.firstWhere((c) => c.id == id);
        final phoneNumber = call.number;
        if (phoneNumber.isNotEmpty) {
          final ok = await _reportService.reportCallAsSpam(phoneNumber);
          if (ok) {
            successCount++;
          } else {
            failCount++;
          }
        }
      }
    }

    setState(() {
      _isReporting = false;
      if (isSms) {
        _selectedSmsIds.clear();
      } else {
        _selectedCallIds.clear();
      }
    });

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            failCount > 0
                ? 'Reported $successCount, $failCount failed'
                : 'Reported $successCount spam to 1909 successfully!',
          ),
          backgroundColor: failCount > 0 ? Colors.orange : Colors.green,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isSmsSelected = _selectedSmsIds.isNotEmpty;
    final isCallSelected = _selectedCallIds.isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Spam Blocker'),
        backgroundColor: Theme.of(context).primaryColor,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadData,
            tooltip: 'Refresh',
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          tabs: const [
            Tab(icon: Icon(Icons.sms), text: 'Messages'),
            Tab(icon: Icon(Icons.phone), text: 'Calls'),
          ],
        ),
      ),
      floatingActionButton: (_selectedSmsIds.isNotEmpty || _selectedCallIds.isNotEmpty)
          ? FloatingActionButton.extended(
              onPressed: _isReporting
                  ? null
                  : () => _reportSpam(isSms: _selectedSmsIds.isNotEmpty),
              icon: _isReporting
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.report),
              label: Text(
                _isReporting
                    ? 'Reporting...'
                    : 'Report Spam (${_selectedSmsIds.isNotEmpty ? _selectedSmsIds.length : _selectedCallIds.length})',
              ),
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            )
          : null,
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildSmsTab(),
          _buildCallsTab(),
        ],
      ),
    );
  }

  Widget _buildSmsTab() {
    if (_isLoadingMessages) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_messages.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.sms, size: 64, color: Colors.grey),
            SizedBox(height: 16),
            Text(
              'No messages found',
              style: TextStyle(fontSize: 18, color: Colors.grey),
            ),
            SizedBox(height: 8),
            Text(
              'Make sure SMS permission is granted',
              style: TextStyle(color: Colors.grey),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadMessages,
      child: ListView.builder(
        itemCount: _messages.length,
        itemBuilder: (context, index) {
          final msg = _messages[index];
          final isSelected = _selectedSmsIds.contains(msg.id);
          return ListTile(
            leading: Checkbox(
              value: isSelected,
              onChanged: (val) {
                setState(() {
                  if (val == true) {
                    _selectedSmsIds.add(msg.id);
                  } else {
                    _selectedSmsIds.remove(msg.id);
                  }
                });
              },
            ),
            title: Text(
              msg.address,
              style: TextStyle(
                fontWeight: msg.isRead ? FontWeight.normal : FontWeight.bold,
              ),
            ),
            subtitle: Text(
              msg.body,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            trailing: Text(
              msg.formattedDate,
              style: const TextStyle(fontSize: 12, color: Colors.grey),
            ),
            onTap: () {
              setState(() {
                if (isSelected) {
                  _selectedSmsIds.remove(msg.id);
                } else {
                  _selectedSmsIds.add(msg.id);
                }
              });
            },
          );
        },
      ),
    );
  }

  Widget _buildCallsTab() {
    if (_isLoadingCalls) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_calls.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.phone, size: 64, color: Colors.grey),
            SizedBox(height: 16),
            Text(
              'No call logs found',
              style: TextStyle(fontSize: 18, color: Colors.grey),
            ),
            SizedBox(height: 8),
            Text(
              'Make sure Phone permission is granted',
              style: TextStyle(color: Colors.grey),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadCalls,
      child: ListView.builder(
        itemCount: _calls.length,
        itemBuilder: (context, index) {
          final call = _calls[index];
          final isSelected = _selectedCallIds.contains(call.id);
          return ListTile(
            leading: Checkbox(
              value: isSelected,
              onChanged: (val) {
                setState(() {
                  if (val == true) {
                    _selectedCallIds.add(call.id);
                  } else {
                    _selectedCallIds.remove(call.id);
                  }
                });
              },
            ),
            title: Text(
              call.name.isNotEmpty ? call.name : call.number,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Row(
              children: [
                Icon(
                  call.type == 1
                      ? Icons.call_received
                      : call.type == 3
                          ? Icons.call_missed
                          : Icons.call_made,
                  size: 14,
                  color: call.type == 3
                      ? Colors.red
                      : call.type == 1
                          ? Colors.green
                          : Colors.blue,
                ),
                const SizedBox(width: 4),
                Text(call.callTypeLabel),
                if (call.durationFormatted.isNotEmpty) ...[
                  const SizedBox(width: 8),
                  Text(call.durationFormatted),
                ],
              ],
            ),
            trailing: Text(
              call.formattedDate,
              style: const TextStyle(fontSize: 12, color: Colors.grey),
            ),
            onTap: () {
              setState(() {
                if (isSelected) {
                  _selectedCallIds.remove(call.id);
                } else {
                  _selectedCallIds.add(call.id);
                }
              });
            },
          );
        },
      ),
    );
  }
}