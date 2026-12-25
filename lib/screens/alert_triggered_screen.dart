import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../services/alert_service.dart';

/// Shows the alert that [AlertService] is running.
class AlertTriggeredScreen extends StatelessWidget {
  const AlertTriggeredScreen({super.key});

  Widget _buildStatusRow(String status) {
    bool isSuccess = status.contains('✅');
    bool isError = status.contains('❌');
    
    return Row(
      children: [
        Icon(
          isSuccess ? Icons.check_circle_outline : 
          isError ? Icons.error_outline : Icons.sync_rounded,
          size: 16,
          color: isSuccess ? Colors.green : isError ? Colors.red : Colors.orange,
        ),
        const SizedBox(width: 8),
        Text(
          status,
          style: GoogleFonts.outfit(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: isSuccess ? Colors.green : isError ? Colors.red : Colors.orange,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final alert = context.watch<AlertService>();
    final isSent = alert.state == AlertState.sent;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) alert.dismiss();
      },
      child: Scaffold(
      backgroundColor: isSent ? Colors.white : AmaanTheme.errorColor.withValues(alpha: 0.05),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(32.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (!isSent) ...[
                Icon(Icons.warning_rounded, size: 80, color: AmaanTheme.errorColor),
                const SizedBox(height: 24),
                Text(
                  'ALERT TRIGGERED',
                  style: GoogleFonts.outfit(
                    fontSize: 28, 
                    fontWeight: FontWeight.bold, 
                    color: AmaanTheme.errorColor,
                    letterSpacing: 1.5,
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Contacting emergency contacts in...',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 16, color: Colors.black54),
                ),
                const SizedBox(height: 40),
                Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox(
                      width: 160,
                      height: 160,
                      child: CircularProgressIndicator(
                        value: alert.countdown / alert.countdownTotal,
                        strokeWidth: 8,
                        backgroundColor: Colors.grey.shade200,
                        valueColor: AlwaysStoppedAnimation<Color>(AmaanTheme.errorColor),
                      ),
                    ),
                    Text(
                      '${alert.countdown}',
                      style: GoogleFonts.outfit(
                        fontSize: 80, 
                        fontWeight: FontWeight.bold, 
                        color: AmaanTheme.errorColor,
                      ),
                    ),
                  ],
                ),
                const Spacer(),
                ElevatedButton(
                  onPressed: alert.state == AlertState.countdown ? alert.dismiss : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.black,
                    minimumSize: const Size(double.infinity, 60),
                  ),
                  child: Text(alert.state == AlertState.countdown ? 'ABORT ALERT' : 'SENDING...'),
                ),
              ] else ...[
                const Icon(Icons.check_circle_rounded, size: 80, color: Colors.green),
                const SizedBox(height: 20),
                Text(
                  alert.contacts.isEmpty ? 'NO CONTACTS TO ALERT' : 'ALERTS DISPATCHED',
                  style: GoogleFonts.outfit(
                    fontSize: 24, 
                    fontWeight: FontWeight.bold, 
                    color: Colors.green,
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: 24),
                Expanded(
                  child: ListView.builder(
                    itemCount: alert.contacts.length,
                    itemBuilder: (context, index) {
                      final contact = alert.contacts[index];
                      final smsStatus = alert.smsStatus(contact);
                      final emailStatus = alert.emailStatus(contact);
                      
                      return Container(
                        margin: const EdgeInsets.only(bottom: 16),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade50,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: Colors.grey.shade200),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(contact.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                            const SizedBox(height: 4),
                            Text(contact.phoneNumber, style: const TextStyle(color: Colors.black54, fontSize: 13)),
                            const Divider(height: 24),
                            _buildStatusRow(smsStatus),
                            if (contact.email.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              _buildStatusRow(emailStatus),
                            ],
                          ],
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: alert.dismiss,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    minimumSize: const Size(double.infinity, 56),
                  ),
                  child: const Text("I'M SAFE NOW"),
                ),
              ],
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
      ),
    );
  }
}
