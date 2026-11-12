
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class RatingManagementScreen extends StatelessWidget {
  const RatingManagementScreen({super.key});

  static const Color _purple = Color(0xFF7047EB);
  static const Color _navy = Color(0xFF20134D);

  String _formatDate(dynamic value) {
    if (value is! Timestamp) return 'Date unavailable';

    final date = value.toDate();
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');

    return '$day/$month/${date.year}';
  }

  Widget _summaryCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE7E5F5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 27),
          const SizedBox(height: 14),
          Text(
            value,
            style: const TextStyle(
              color: _navy,
              fontSize: 25,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
          ),
        ],
      ),
    );
  }

  Widget _distributionRow(int stars, int count, int total) {
    final percentage = total == 0 ? 0.0 : count / total;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          SizedBox(
            width: 48,
            child: Text(
              '$stars ★',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: LinearProgressIndicator(
                value: percentage,
                minHeight: 10,
                backgroundColor: const Color(0xFFEDEAF7),
                color: Colors.amber.shade600,
              ),
            ),
          ),
          const SizedBox(width: 12),
          SizedBox(
            width: 32,
            child: Text(
              '$count',
              textAlign: TextAlign.end,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('app_ratings')
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.lock_outline, size: 48, color: Colors.red),
                  const SizedBox(height: 12),
                  const Text(
                    'Unable to load app ratings',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${snapshot.error}',
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          );
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(color: _purple),
          );
        }

        final docs = snapshot.data?.docs ?? [];

        final ratings = docs
            .map((doc) => (doc.data()['rating'] as num?)?.toInt() ?? 0)
            .where((rating) => rating >= 1 && rating <= 5)
            .toList();

        final total = ratings.length;
        final sum = ratings.fold<int>(0, (a, b) => a + b);
        final average = total == 0 ? 0.0 : sum / total;

        final distribution = <int, int>{
          for (int star = 1; star <= 5; star++)
            star: ratings.where((rating) => rating == star).length,
        };

        final sortedDocs = [...docs]
          ..sort((a, b) {
            final aDate = a.data()['updatedAt'];
            final bDate = b.data()['updatedAt'];

            final aMillis =
                aDate is Timestamp ? aDate.millisecondsSinceEpoch : 0;
            final bMillis =
                bDate is Timestamp ? bDate.millisecondsSinceEpoch : 0;

            return bMillis.compareTo(aMillis);
          });

        return RefreshIndicator(
          color: _purple,
          onRefresh: () async {
            await FirebaseFirestore.instance
                .collection('app_ratings')
                .get(const GetOptions(source: Source.server));
          },
          child: ListView(
            padding: const EdgeInsets.all(22),
            children: [
              const Text(
                'App Rating Overview',
                style: TextStyle(
                  color: _navy,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Monitor user ratings and feedback for E-Wallet.',
                style: TextStyle(color: Colors.grey.shade600),
              ),
              const SizedBox(height: 20),

              LayoutBuilder(
                builder: (context, constraints) {
                  final columns = constraints.maxWidth >= 650 ? 3 : 1;

                  return GridView.count(
                    crossAxisCount: columns,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: columns == 1 ? 3.0 : 1.35,
                    children: [
                      _summaryCard(
                        title: 'Average Rating',
                        value: '${average.toStringAsFixed(1)} / 5',
                        icon: Icons.star_rounded,
                        color: Colors.amber.shade700,
                      ),
                      _summaryCard(
                        title: 'Total Ratings',
                        value: '$total',
                        icon: Icons.rate_review_rounded,
                        color: _purple,
                      ),
                      _summaryCard(
                        title: 'Five-Star Ratings',
                        value: '${distribution[5]}',
                        icon: Icons.verified_rounded,
                        color: Colors.green,
                      ),
                    ],
                  );
                },
              ),

              const SizedBox(height: 22),

              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: const Color(0xFFE7E5F5)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Rating Distribution',
                      style: TextStyle(
                        color: _navy,
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 14),
                    for (int star = 5; star >= 1; star--)
                      _distributionRow(
                        star,
                        distribution[star] ?? 0,
                        total,
                      ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              const Text(
                'Recent User Feedback',
                style: TextStyle(
                  color: _navy,
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 12),

              if (sortedDocs.isEmpty)
                Container(
                  padding: const EdgeInsets.all(28),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: const Column(
                    children: [
                      Icon(
                        Icons.rate_review_outlined,
                        size: 42,
                        color: Colors.grey,
                      ),
                      SizedBox(height: 10),
                      Text('No ratings submitted yet.'),
                    ],
                  ),
                )
              else
                for (final doc in sortedDocs)
                  Builder(
                    builder: (context) {
                      final data = doc.data();
                      final rating =
                          (data['rating'] as num?)?.toInt() ?? 0;
                      final feedback =
                          data['feedback']?.toString().trim() ?? '';

                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: const Color(0xFFE7E5F5),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(
                                  Icons.person_outline_rounded,
                                  color: _purple,
                                ),
                                const SizedBox(width: 8),
                            Expanded(
                              child: FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                                future: FirebaseFirestore.instance
                                    .collection('users')
                                    .doc(doc.id)
                                    .get(),
                                builder: (context, userSnapshot) {
                                  final userData = userSnapshot.data?.data();
                                  final userName =
                                      userData?['fullName']?.toString().trim();

                                  return Text(
                                    userName != null && userName.isNotEmpty
                                        ? userName
                                        : 'Unknown User',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 13,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  );
                                },
                              ),
                            ),
                                Text(
                                  _formatDate(data['updatedAt']),
                                  style: TextStyle(
                                    color: Colors.grey.shade600,
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                for (int i = 1; i <= 5; i++)
                                  Icon(
                                    i <= rating
                                        ? Icons.star_rounded
                                        : Icons.star_outline_rounded,
                                    color: Colors.amber.shade600,
                                    size: 21,
                                  ),
                                const SizedBox(width: 8),
                                Text(
                                  '$rating / 5',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                            if (feedback.isNotEmpty) ...[
                              const SizedBox(height: 10),
                              Text(
                                feedback,
                                style: const TextStyle(height: 1.4),
                              ),
                            ] else ...[
                              const SizedBox(height: 8),
                              Text(
                                'No written feedback.',
                                style: TextStyle(
                                  color: Colors.grey.shade500,
                                  fontStyle: FontStyle.italic,
                                ),
                              ),
                            ],
                          ],
                        ),
                      );
                    },
                  ),
            ],
          ),
        );
      },
    );
  }
}
