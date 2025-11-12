import 'package:flutter/material.dart';
import 'package:ecommerce_app/providers/cart_provider.dart'; // 1. ADD THIS
import 'package:provider/provider.dart'; // 2. ADD THIS
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

// 1. Change StatelessWidget to StatefulWidget
class ProductDetailScreen extends StatefulWidget {

  // 2. We will pass in the product's data (the map)
  final Map<String, dynamic> productData;
  // 3. We'll also pass the unique product ID (critical for 'Add to Cart' later)
  final String productId;

  // 4. The constructor takes both parameters
  const ProductDetailScreen({
    super.key,
    required this.productData,
    required this.productId,
  });

  @override
  // 5. Create the State class
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

// 6. Rename the main class to _ProductDetailScreenState and extend State
class _ProductDetailScreenState extends State<ProductDetailScreen> {

  // 7. ADD OUR NEW STATE VARIABLE FOR QUANTITY

  int _quantity = 1;
  int _selectedRating = 0;
  final TextEditingController _ratingCommentController = TextEditingController();
  bool _loadedUserRating = false;

  // 8. ADD THIS FUNCTION
  void _incrementQuantity() {
    setState(() {
      _quantity++;
    });
  }

  // 9. ADD THIS FUNCTION
  void _decrementQuantity() {
    // We don't want to go below 1
    if (_quantity > 1) {
      setState(() {
        _quantity--;
      });
    }
  }

  // DELETE REVIEW FUNCTION
  Future<void> _deleteReview(String reviewId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Review?'),
        content: const Text('Are you sure you want to delete this review?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await FirebaseFirestore.instance
            .collection('products')
            .doc(widget.productId)
            .collection('ratings')
            .doc(reviewId)
            .delete();

        // Recalculate aggregates
        final ratingsSnap = await FirebaseFirestore.instance
            .collection('products')
            .doc(widget.productId)
            .collection('ratings')
            .get();
        final docs = ratingsSnap.docs;
        final c = docs.length;
        double a = 0.0;
        if (c > 0) {
          final s = docs.fold<int>(0, (p, d) => p + (d['rating'] as int));
          a = s / c;
        }
        await FirebaseFirestore.instance
            .collection('products')
            .doc(widget.productId)
            .set({
          'averageRating': a,
          'ratingCount': c,
        }, SetOptions(merge: true));

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Review deleted successfully'),
            duration: Duration(seconds: 2),
          ),
        );
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to delete review: $e')),
        );
      }
    }
  }

  // EDIT REVIEW FUNCTION
  void _showEditReviewDialog(BuildContext context, String reviewId, int initialRating, String initialComment) {
    int editedRating = initialRating;
    final TextEditingController editCommentController = TextEditingController(text: initialComment);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Edit Review'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Rating:'),
              const SizedBox(height: 8),
              StatefulBuilder(
                builder: (context, setState) => Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(5, (index) {
                    return IconButton(
                      icon: Icon(
                        editedRating > index ? Icons.star : Icons.star_border,
                        color: Colors.amber,
                      ),
                      onPressed: () {
                        setState(() {
                          editedRating = index + 1;
                        });
                      },
                    );
                  }),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: editCommentController,
                decoration: const InputDecoration(
                  labelText: 'Comment (optional)',
                  border: OutlineInputBorder(),
                ),
                maxLines: 3,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              try {
                await FirebaseFirestore.instance
                    .collection('products')
                    .doc(widget.productId)
                    .collection('ratings')
                    .doc(reviewId)
                    .update({
                  'rating': editedRating,
                  'comment': editCommentController.text.trim(),
                });

                // Recalculate aggregates
                final ratingsSnap = await FirebaseFirestore.instance
                    .collection('products')
                    .doc(widget.productId)
                    .collection('ratings')
                    .get();
                final docs = ratingsSnap.docs;
                final c = docs.length;
                double a = 0.0;
                if (c > 0) {
                  final s = docs.fold<int>(0, (p, d) => p + (d['rating'] as int));
                  a = s / c;
                }
                await FirebaseFirestore.instance
                    .collection('products')
                    .doc(widget.productId)
                    .set({
                  'averageRating': a,
                  'ratingCount': c,
                }, SetOptions(merge: true));

                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Review updated successfully'),
                    duration: Duration(seconds: 2),
                  ),
                );
              } catch (e) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Failed to update review: $e')),
                );
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {

    // 1. We now access productData using 'widget.'

  final String name = widget.productData['name'];
  final String description = widget.productData['description'];
  final String imageUrl = widget.productData['imageUrl'];
  final double price = widget.productData['price'];

    // 2. Get the CartProvider (same as before)
    final cart = Provider.of<CartProvider>(context, listen: false);

    // 2. The main screen widget
    return Scaffold(
      appBar: AppBar(
        // 3. Show the product name in the top bar
        title: Text(name),
      ),
      // 4. This allows scrolling if the description is very long
      body: SingleChildScrollView(
        child: Column(
          // 5. Make children fill the width
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
          

            // 6. The large product image
            Image.network(
              imageUrl,
              height: 300, // Give it a fixed height
              fit: BoxFit.cover, // Make it fill the space
              // 7. Add the same loading/error builders as the card
              loadingBuilder: (context, child, loadingProgress) {
                if (loadingProgress == null) return child;
                return const SizedBox(
                  height: 300,
                  child: Center(child: CircularProgressIndicator()),
                );
              },
              errorBuilder: (context, error, stackTrace) {
                return const SizedBox(
                  height: 300,
                  child: Center(child: Icon(Icons.broken_image, size: 100)),
                );
              },
            ),

            // 8. A Padding widget to contain all the text
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [

                  // 9. Product Name (large font)
                  Text(
                    name,
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),

                  // 10. Price (large font, different color)
                  Text(
                    '\u20B1 ${price.toStringAsFixed(2)}',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w600,
                      color: Colors.deepPurple,
                    ),
                  ),
                  const SizedBox(height: 16),

                  // 11. A horizontal dividing line
                  const Divider(thickness: 1),
                  const SizedBox(height: 16),

                  // ... ratings UI moved below the 'About this item' section

                  // 12. The full description
                  Text(
                    'About this item',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    description,
                    style: const TextStyle(
                      fontSize: 16,
                      height: 1.5, // Adds line spacing for readability
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Product Ratings UI (moved here — below the About section)
                  StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance
                        .collection('products')
                        .doc(widget.productId)
                        .collection('ratings')
                        .snapshots(),
                    builder: (context, snapshot) {
                      double avg = 0.0;
                      int count = 0;
                      if (snapshot.hasData) {
                        final docs = snapshot.data!.docs;
                        count = docs.length;
                        if (count > 0) {
                          final sum = docs.fold<int>(0, (prev, d) => prev + (d['rating'] as int));
                          avg = sum / count;
                        }

                        // Prefill user's rating once
                        if (!_loadedUserRating) {
                          final user = FirebaseAuth.instance.currentUser;
                          if (user != null) {
                            QueryDocumentSnapshot? userDoc;
                            for (final d in docs) {
                              if (d['userId'] == user.uid) {
                                userDoc = d;
                                break;
                              }
                            }
                            if (userDoc != null) {
                              final userRating = userDoc['rating'] as int?;
                              final userComment = userDoc['comment'] as String?;
                              if (userRating != null) {
                                // avoid calling setState repeatedly
                                WidgetsBinding.instance.addPostFrameCallback((_) {
                                  setState(() {
                                    _selectedRating = userRating;
                                    if (userComment != null) {
                                      _ratingCommentController.text = userComment;
                                    }
                                    _loadedUserRating = true;
                                  });
                                });
                              } else {
                                _loadedUserRating = true;
                              }
                            } else {
                              _loadedUserRating = true;
                            }
                          } else {
                            _loadedUserRating = true;
                          }
                        }
                      }

                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text('Rating: ', style: Theme.of(context).textTheme.titleMedium),
                                if (count > 0) ...[
                                  Icon(Icons.star, color: Colors.amber, size: 18),
                                  const SizedBox(width: 4),
                                  Text('${avg.toStringAsFixed(1)}', style: const TextStyle(fontWeight: FontWeight.bold)),
                                  const SizedBox(width: 8),
                                  Text('($count)')
                                ] else ...[
                                  Text('No ratings yet', style: TextStyle(color: Colors.grey[600])),
                                ]
                              ],
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: List.generate(5, (index) {
                                return IconButton(
                                  icon: Icon(
                                    _selectedRating > index ? Icons.star : Icons.star_border,
                                    color: Colors.amber,
                                  ),
                                  onPressed: () {
                                    setState(() {
                                      _selectedRating = index + 1;
                                    });
                                  },
                                );
                              }),
                            ),
                            TextField(
                              controller: _ratingCommentController,
                              decoration: const InputDecoration(
                                labelText: 'Leave a comment (optional)',
                                border: OutlineInputBorder(),
                              ),
                              maxLines: 2,
                            ),
                            const SizedBox(height: 8),
                            ElevatedButton.icon(
                              onPressed: _selectedRating == 0
                                  ? null
                                  : () async {
                                      final user = FirebaseAuth.instance.currentUser;
                                      if (user == null) {
                                        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                                          content: Text('Please log in to submit a rating.'),
                                        ));
                                        return;
                                      }

                                      final ratingRef = FirebaseFirestore.instance
                                          .collection('products')
                                          .doc(widget.productId)
                                          .collection('ratings')
                                          .doc(user.uid);

                                      try {
                                        await ratingRef.set({
                                          'userId': user.uid,
                                          'rating': _selectedRating,
                                          'comment': _ratingCommentController.text.trim(),
                                          'createdAt': FieldValue.serverTimestamp(),
                                        });

                                        // Recalculate aggregates and update product doc
                                        final ratingsSnap = await FirebaseFirestore.instance
                                            .collection('products')
                                            .doc(widget.productId)
                                            .collection('ratings')
                                            .get();
                                        final docs = ratingsSnap.docs;
                                        final c = docs.length;
                                        double a = 0.0;
                                        if (c > 0) {
                                          final s = docs.fold<int>(0, (p, d) => p + (d['rating'] as int));
                                          a = s / c;
                                        }
                                        await FirebaseFirestore.instance
                                            .collection('products')
                                            .doc(widget.productId)
                                            .set({
                                          'averageRating': a,
                                          'ratingCount': c,
                                        }, SetOptions(merge: true));

                                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                                          content: Text('Thanks for rating $name $_selectedRating stars!'),
                                          duration: const Duration(seconds: 2),
                                        ));
                                      } catch (e) {
                                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                                          content: Text('Failed to submit rating: $e'),
                                        ));
                                      }
                                    },
                              icon: const Icon(Icons.send),
                              label: const Text('Submit Rating'),
                            ),
                            const SizedBox(height: 8),

                            // Show recent comments (up to 3)
                            if (snapshot.hasData && snapshot.data!.docs.isNotEmpty) ...[
                              const Divider(),
                              const SizedBox(height: 8),
                              Text('Reviews', style: Theme.of(context).textTheme.titleSmall),
                              const SizedBox(height: 8),
                              ...snapshot.data!.docs.reversed
                                  .take(3)
                                  .map((d) {
                                final rating = d['rating'] as int? ?? 0;
                                final comment = d['comment'] as String? ?? '';
                                final userId = d['userId'] as String? ?? '';
                                final currentUser = FirebaseAuth.instance.currentUser;
                                final isOwnReview = currentUser?.uid == userId;
                                
                                return Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 8.0),
                                  child: Container(
                                    decoration: BoxDecoration(
                                      border: Border.all(color: Colors.grey[300]!),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    padding: const EdgeInsets.all(8.0),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Icon(Icons.person, size: 28, color: Colors.grey[700]),
                                            const SizedBox(width: 8),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                children: [
                                                  Row(
                                                    children: List.generate(5, (i) => Icon(i < rating ? Icons.star : Icons.star_border, color: Colors.amber, size: 14)),
                                                  ),
                                                  if (comment.isNotEmpty) ...[
                                                    const SizedBox(height: 4),
                                                    Text(comment),
                                                  ]
                                                ],
                                              ),
                                            ),
                                            if (isOwnReview) ...[
                                              PopupMenuButton<String>(
                                                onSelected: (value) async {
                                                  if (value == 'edit') {
                                                    // Show edit dialog
                                                    _showEditReviewDialog(context, d.id, rating, comment);
                                                  } else if (value == 'delete') {
                                                    // Delete review
                                                    _deleteReview(d.id);
                                                  }
                                                },
                                                itemBuilder: (BuildContext context) => [
                                                  const PopupMenuItem(
                                                    value: 'edit',
                                                    child: Row(
                                                      children: [
                                                        Icon(Icons.edit, size: 16),
                                                        SizedBox(width: 8),
                                                        Text('Edit'),
                                                      ],
                                                    ),
                                                  ),
                                                  const PopupMenuItem(
                                                    value: 'delete',
                                                    child: Row(
                                                      children: [
                                                        Icon(Icons.delete, size: 16, color: Colors.red),
                                                        SizedBox(width: 8),
                                                        Text('Delete', style: TextStyle(color: Colors.red)),
                                                      ],
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ]
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              }).toList(),
                            ]
                          ],
                        ),
                      );
                    },
                  ),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // 5. DECREMENT BUTTON
                      IconButton.filledTonal(
                        icon: const Icon(Icons.remove),
                        onPressed: _decrementQuantity,
                      ),

                      // 6. QUANTITY DISPLAY
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: Text(
                          '$_quantity', // 7. Display our state variable
                          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                        ),
                      ),

                      // 8. INCREMENT BUTTON
                      IconButton.filled(
                        icon: const Icon(Icons.add),
                        onPressed: _incrementQuantity,
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // 9. Find your "Add to Cart" button
                  ElevatedButton.icon(
                    onPressed: () {
                      // 10. --- THIS IS THE UPDATED LOGIC ---
                      //    We now pass the _quantity from our state
                      cart.addItem(
                        widget.productId,
                        name,
                        price,
                        _quantity, // 11. Pass the selected quantity
                      );

                      // 12. Update the SnackBar message
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Added $_quantity x $name to cart!'),
                          duration: const Duration(seconds: 2),
                        ),
                      );
                    },
                    icon: const Icon(Icons.shopping_cart_outlined),
                    label: const Text('Add to Cart'),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      textStyle: const TextStyle(fontSize: 18),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
