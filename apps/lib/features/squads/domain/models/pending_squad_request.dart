/// A request to join a squad that its leader has not answered yet.
class PendingSquadRequest {
  const PendingSquadRequest({required this.squadId, required this.squadName, required this.requestedAt});

  final String squadId;
  final String squadName;
  final DateTime requestedAt;

  factory PendingSquadRequest.fromJson(Map<String, dynamic> json) => PendingSquadRequest(
        squadId: json['squadId'] as String,
        squadName: json['squadName'] as String,
        requestedAt: DateTime.parse(json['requestedAt'] as String),
      );
}
