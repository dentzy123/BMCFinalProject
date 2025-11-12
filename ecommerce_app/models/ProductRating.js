const mongoose = require('mongoose');
const { Schema } = mongoose;

const ProductRatingSchema = new Schema({
	// reference to your existing Product model
	product: { type: Schema.Types.ObjectId, ref: 'Product', required: true },
	// reference to your existing User model (who rated)
	user: { type: Schema.Types.ObjectId, ref: 'User', required: true },
	rating: { type: Number, required: true, min: 1, max: 5 },
	review: { type: String, trim: true },
}, { timestamps: true });

// ensure one rating per user per product
ProductRatingSchema.index({ product: 1, user: 1 }, { unique: true });

module.exports = mongoose.model('ProductRating', ProductRatingSchema);
