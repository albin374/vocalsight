# Backend API and Admin Dashboard

This directory contains the FastAPI backend for the application along with an admin dashboard for monitoring user activity.

## Setup

1. Install the required dependencies:
   ```bash
   pip install -r requirements.txt
   ```

2. Initialize the database and create the default admin user:
   ```bash
   python init_admin.py
   ```
   
   This creates an admin user with:
   - Username: `admin`
   - Password: `admin123`

   You can also specify custom credentials:
   ```bash
   python init_admin.py your_username your_password
   ```

## Running the Server

Start the FastAPI server:
```bash
python main.py
```

The server will be available at `http://localhost:8000`

## Admin Dashboard

Access the admin dashboard at `http://localhost:8000`

Login with the admin credentials you created during setup.

### Features

- **User Activity Monitoring**: View detailed information about user interactions with app features
- **Feature Analytics**: See which features are most popular and how often they're used
- **Real-time Data**: Dashboard updates with the latest analytics data
- **Responsive Design**: Works on desktop and mobile devices

### Dashboard Sections

1. **Statistics Overview**:
   - Total registered users
   - Active features count
   - Total user interactions
   - Most used feature

2. **User Activity Tab**:
   - Detailed view of user interactions with features
   - Shows user ID, username, feature used, usage count, and last used timestamp

3. **Feature Analytics Tab**:
   - Aggregated view of feature usage
   - Shows feature name, total usage count, and last used timestamp

## API Endpoints

### User Authentication
- `POST /register` - Register a new user
- `POST /login` - Login with phone number

### Admin
- `POST /admin/create` - Create a new admin user
- `POST /admin/login` - Admin login

### Analytics
- `POST /analytics/record` - Record user feature usage
- `GET /analytics/summary` - Get feature usage summary (admin only)
- `GET /analytics/user-details` - Get detailed user analytics (admin only)

All admin endpoints require HTTP Basic Authentication.

## Database

The application uses SQLite with SQLAlchemy ORM. The database file is `auth.db`.

### Tables
1. `users` - Registered application users
2. `admins` - Admin dashboard users
3. `user_analytics` - User feature usage tracking

## Security

- Admin endpoints are protected with HTTP Basic Authentication
- Passwords are hashed using SHA-256
- CORS is enabled for development (allows all origins)