from fastapi import FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel, Field
from typing import Optional
import mysql.connector
from datetime import datetime
import sys
import os
sys.path.append(os.path.dirname(os.path.abspath(__file__)))
from sentiment_analyzer import SentimentAnalyzer

# Initialize FastAPI app
app = FastAPI(
    title="Product Review Sentiment Analysis API",
    description="API for analyzing sentiment of product reviews using TF-IDF",
    version="1.0.0"
)

# CORS configuration
app.add_middleware(
    CORSMiddleware,
    allow_origins=["http://localhost:5173", "http://localhost:5000"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# Initialize sentiment analyzer with XGBoost model and vectorizer
# It will automatically try to load xgboost_sentiment_model.json first
print("🚀 Initializing Sentiment Analyzer with XGBoost + Feature Engineering...")
sentiment_analyzer = SentimentAnalyzer(
    model_path='xgboost_model.pkl',
    vectorizer_path='tfidf_vectorizer.pkl'
)
print("✅ Sentiment Analyzer ready with TF-IDF + 11 Engineered Features!")

def get_db_connection():
    """Create and return database connection"""
    try:
        connection = mysql.connector.connect(
            host="localhost",
            user="root",
            password="Tuhin@2025",
            database="jkkniu-mart"
        )
        return connection
    except Exception as e:
        print(f"❌ Database connection error: {e}")
        raise HTTPException(status_code=500, detail="Database connection failed")

# Pydantic models
class ReviewInput(BaseModel):
    product_id: int = Field(..., description="Product ID")
    reviewer: str = Field(..., min_length=1, max_length=100, description="Reviewer name")
    review_description: str = Field(..., min_length=5, max_length=1000, description="Review text")
    
class ReviewResponse(BaseModel):
    success: bool
    message: str
    review_id: Optional[int] = None
    sentiment_analysis: dict

class SentimentAnalysisRequest(BaseModel):
    text: str = Field(..., min_length=1, description="Text to analyze")

# API Endpoints
@app.get("/")
async def root():
    """Root endpoint"""
    return {
        "message": "Product Review Sentiment Analysis API with TF-IDF + XGBoost + Feature Engineering",
        "version": "2.0.0",
        "status": "running",
        "model_info": {
            "algorithm": "XGBoost + TF-IDF + 11 Engineered Features",
            "model": type(sentiment_analyzer.model).__name__ if sentiment_analyzer.model else "Not loaded",
            "vectorizer": type(sentiment_analyzer.vectorizer).__name__ if sentiment_analyzer.vectorizer else "Not loaded",
            "vocabulary_size": len(sentiment_analyzer.vectorizer.vocabulary_) if sentiment_analyzer.vectorizer else 0,
            "engineered_features": len(sentiment_analyzer.feature_cols),
            "feature_names": sentiment_analyzer.feature_cols
        },
        "endpoints": {
            "analyze": "/api/analyze-sentiment",
            "review": "/api/reviews/add",
            "get_reviews": "/api/reviews/{product_id}",
            "health": "/health"
        }
    }

@app.post("/api/analyze-sentiment")
async def analyze_sentiment(request: SentimentAnalysisRequest):
    """Analyze sentiment of given text using TF-IDF + Feature Engineering + XGBoost"""
    try:
        result = sentiment_analyzer.analyze_sentiment(request.text)
        return {
            "success": True,
            "text": request.text,
            "analysis": result
        }
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Sentiment analysis failed: {str(e)}")

@app.post("/api/reviews/add", response_model=ReviewResponse)
async def add_review(review: ReviewInput):
    """Add a new product review with automatic sentiment analysis using XGBoost + Feature Engineering"""
    try:
        # Analyze sentiment using TF-IDF + Feature Engineering + XGBoost
        print(f"📝 Analyzing review: {review.review_description[:100]}...")
        sentiment_result = sentiment_analyzer.analyze_sentiment(review.review_description)
        print(f"✅ Sentiment result: {sentiment_result}")
        
        # Get database connection
        conn = get_db_connection()
        cursor = conn.cursor()
        
        # Insert review with sentiment data
        insert_query = """
            INSERT INTO reviews 
            (product_id, reviewer, review_description, number_of_star, date, 
             sentiment, confidence, sentiment_color, text_color)
            VALUES (%s, %s, %s, %s, %s, %s, %s, %s, %s)
        """
        
        current_date = datetime.now().strftime('%Y-%m-%d')
        
        values = (
            review.product_id,
            review.reviewer,
            review.review_description,
            sentiment_result['rating'],
            current_date,
            sentiment_result['sentiment'],
            sentiment_result['confidence'],
            sentiment_result['color'],
            sentiment_result['text_color']
        )
        
        cursor.execute(insert_query, values)
        conn.commit()
        
        review_id = cursor.lastrowid
        
        cursor.close()
        conn.close()
        
        return ReviewResponse(
            success=True,
            message="Review added successfully with XGBoost + TF-IDF + Feature Engineering",
            review_id=review_id,
            sentiment_analysis=sentiment_result
        )
        
    except mysql.connector.Error as db_error:
        print(f"❌ Database error: {db_error}")
        import traceback
        traceback.print_exc()
        raise HTTPException(status_code=500, detail=f"Database error: {str(db_error)}")
    except Exception as e:
        print(f"❌ Error adding review: {e}")
        import traceback
        traceback.print_exc()
        raise HTTPException(status_code=500, detail=f"Error adding review: {str(e)}")

@app.get("/api/reviews/{product_id}")
async def get_reviews(product_id: int):
    """Get all reviews for a specific product with sentiment data"""
    try:
        conn = get_db_connection()
        cursor = conn.cursor(dictionary=True)
        
        query = """
            SELECT id, product_id, reviewer, review_description, 
                   number_of_star, date, sentiment, confidence, 
                   sentiment_color, text_color
            FROM reviews 
            WHERE product_id = %s
            ORDER BY date DESC
        """
        
        cursor.execute(query, (product_id,))
        reviews = cursor.fetchall()
        
        cursor.close()
        conn.close()
        
        if not reviews:
            return {
                "success": True,
                "message": "No reviews found for this product",
                "reviews": []
            }
        
        return {
            "success": True,
            "message": f"Found {len(reviews)} reviews",
            "count": len(reviews),
            "reviews": reviews
        }
        
    except mysql.connector.Error as db_error:
        raise HTTPException(status_code=500, detail=f"Database error: {str(db_error)}")
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Error fetching reviews: {str(e)}")

@app.get("/health")
async def health_check():
    """Health check endpoint"""
    return {
        "status": "healthy",
        "model_loaded": sentiment_analyzer.model is not None,
        "vectorizer_loaded": sentiment_analyzer.vectorizer is not None,
        "model_info": {
            "type": type(sentiment_analyzer.model).__name__ if sentiment_analyzer.model else None,
            "algorithm": "XGBoost + TF-IDF + 11 Engineered Features"
        },
        "vectorizer_info": {
            "type": type(sentiment_analyzer.vectorizer).__name__ if sentiment_analyzer.vectorizer else None,
            "vocabulary_size": len(sentiment_analyzer.vectorizer.vocabulary_) if sentiment_analyzer.vectorizer else 0
        },
        "features": {
            "engineered_features": sentiment_analyzer.feature_cols,
            "total_features": len(sentiment_analyzer.feature_cols)
        },
        "timestamp": datetime.now().isoformat()
    }

if __name__ == "__main__":
    import uvicorn
    print("=" * 60)
    print("🚀 Starting Sentiment Analysis API Server")
    print("   Algorithm: XGBoost + TF-IDF + 11 Engineered Features")
    print("=" * 60)
    print("📍 Server: http://0.0.0.0:8000")
    print("📚 API Docs: http://localhost:8000/docs")
    print("📖 ReDoc: http://localhost:8000/redoc")
    print("=" * 60)
    uvicorn.run(app, host="0.0.0.0", port=8000)
