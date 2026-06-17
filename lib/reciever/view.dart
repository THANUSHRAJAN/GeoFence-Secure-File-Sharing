/*
class ComplaintDetailsPage extends StatelessWidget {
  final String complaintId;
  final String date;
  final String description;
  final String location;
  final String imageUrl;

  ComplaintDetailsPage({
    required this.complaintId,
    required this.date,
    required this.description,
    required this.location,
    required this.imageUrl,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("Complaint Details"),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (imageUrl.isNotEmpty)
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.network(
                  imageUrl,
                  width: double.infinity,
                  fit: BoxFit.cover,
                ),
              ),
            SizedBox(height: 20),
            Text("📅 Date: $date",
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            SizedBox(height: 10),
            Text("📍 Location: $location", style: TextStyle(fontSize: 16)),
            SizedBox(height: 10),
            Text("📜 Description:", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            SizedBox(height: 5),
            Text(description, style: TextStyle(fontSize: 16)),
            SizedBox(height: 20),
            ElevatedButton(
              onPressed: () {
                // Action to take
              },
              child: Text("Take Action"),
            ),
          ],
        ),
      ),
    );
  }
}*/
