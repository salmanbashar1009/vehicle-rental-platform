import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';

import '../../components/ui/ui_primitives.dart';
import '../../core/config/app_config.dart';
import '../../core/http/api_client.dart';
import '../../core/http/api_error.dart';
import '../../core/seo/seo_service.dart';

/// Interactive Contact Us page wired to POST /api/v1/public/inquiries.
@client
class ContactPage extends StatefulComponent {
  const ContactPage({super.key});

  @override
  State<ContactPage> createState() => _ContactPageState();
}

class _ContactPageState extends State<ContactPage> {
  final ApiClient _api = ApiClient();
  String _name = '';
  String _email = '';
  String _phone = '';
  String _subject = 'General Inquiry';
  String _message = '';
  bool _submitting = false;
  bool _submitted = false;
  String? _inquiryId;
  String? _error;

  Future<void> _submit() async {
    if (_name.trim().length < 2 || !_email.contains('@') || _message.trim().length < 10) {
      setState(() => _error = 'Please enter your name, a valid email, and at least 10 characters.');
      return;
    }
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final res = await _api.post(
        '/public/inquiries',
        body: {
          'full_name': _name.trim(),
          'email': _email.trim(),
          if (_phone.trim().length >= 6) 'phone': _phone.trim(),
          'subject': _subject.trim().isEmpty ? 'General Inquiry' : _subject.trim(),
          'message': _message.trim(),
        },
      ) as Map<String, dynamic>;
      setState(() {
        _submitted = true;
        _submitting = false;
        _inquiryId = res['id']?.toString();
      });
    } on ApiError catch (e) {
      setState(() {
        _error = e.message;
        _submitting = false;
      });
    } catch (_) {
      setState(() {
        _error = 'Unable to send inquiry right now. Please try again.';
        _submitting = false;
      });
    }
  }

  @override
  Component build(BuildContext context) {
    final seo = SeoMetadata(
      title: 'Contact Us',
      description: 'Reach VeloFleet dispatch and customer support for corporate accounts, events, and custom bookings.',
      path: '/contact',
    );
    return section(classes: 'vf-section', [
      Document.head(title: '${seo.title} | ${AppConfig.brandName}', children: seo.toHeadComponents()),
      div(classes: 'vf-container vf-grid-2', [
        div(classes: 'vf-card', [
          h1([Component.text('Contact Dispatch & Support')]),
          p(classes: 'vf-muted', [Component.text('24/7 operational support for active trips and corporate enquiries.')]),
          p([strong([Component.text('Phone: ')]), Component.text(AppConfig.supportPhone)]),
          p([strong([Component.text('Email: ')]), Component.text(AppConfig.supportEmail)]),
        ]),
        div(classes: 'vf-card', [
          h2([Component.text('Send a Message')]),
          if (_submitted) ...[
            div(classes: 'vf-badge vf-badge--success', [
              Component.text('Inquiry received. Our team will respond shortly.'),
            ]),
            if (_inquiryId != null)
              p(classes: 'vf-mono', [Component.text('Reference ID: $_inquiryId')]),
          ] else ...[
            if (_error != null) ErrorBanner(message: _error!),
            div(classes: 'vf-field', [
              label(classes: 'vf-label', htmlFor: 'contact-name', [Component.text('Full Name')]),
              input(id: 'contact-name', classes: 'vf-input', value: _name, onInput: (v) => _name = v.toString()),
            ]),
            div(classes: 'vf-grid-2', [
              div(classes: 'vf-field', [
                label(classes: 'vf-label', htmlFor: 'contact-email', [Component.text('Email Address')]),
                input(id: 'contact-email', classes: 'vf-input', type: InputType.email, value: _email, onInput: (v) => _email = v.toString()),
              ]),
              div(classes: 'vf-field', [
                label(classes: 'vf-label', htmlFor: 'contact-phone', [Component.text('Phone (Optional)')]),
                input(id: 'contact-phone', classes: 'vf-input', value: _phone, onInput: (v) => _phone = v.toString()),
              ]),
            ]),
            div(classes: 'vf-field', [
              label(classes: 'vf-label', htmlFor: 'contact-sub', [Component.text('Subject')]),
              input(id: 'contact-sub', classes: 'vf-input', value: _subject, onInput: (v) => _subject = v.toString()),
            ]),
            div(classes: 'vf-field', [
              label(classes: 'vf-label', htmlFor: 'contact-msg', [Component.text('Message')]),
              textarea(id: 'contact-msg', classes: 'vf-textarea', onInput: (v) => _message = v, [Component.text(_message)]),
            ]),
            button(
              classes: 'vf-btn vf-btn--primary',
              type: ButtonType.button,
              disabled: _submitting,
              onClick: _submit,
              [Component.text(_submitting ? 'Sending...' : 'Send Inquiry')],
            ),
          ],
        ]),
      ]),
    ]);
  }
}
