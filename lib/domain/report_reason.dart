/// Why something is reported; the codes are the server's.
enum ReportReason {
  spam('spam', 'Spam or a scam'),
  harassment('harassment', 'Harassment or bullying'),
  hate('hate', 'Hate speech'),
  sexual('sexual', 'Sexual content'),
  violence('violence', 'Violence or threats'),
  selfHarm('self_harm', 'Self-harm'),
  childSafety('child_safety', 'Harm to a child'),
  privacy('privacy', 'Shares private information'),
  other('other', 'Something else');

  const ReportReason(this.code, this.label);

  final String code;
  final String label;
}
