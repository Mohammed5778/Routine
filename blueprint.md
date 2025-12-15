# Project Blueprint

## Overview

A personal task manager application designed to help users organize their daily routines, appointments, and medication schedules. The app utilizes persistent storage to ensure tasks are saved even when the app is closed. It provides reliable notifications and includes a motivational statistics screen to encourage productivity.

## Style, Design, and Features

*   **UI:** Modern, clean, and intuitive design with a tab-based interface for different task categories.
*   **Theming:** A consistent color scheme and typography using Google Fonts.
*   **Task Management:** Users can create, edit, delete, and mark tasks as complete.
*   **Persistent Storage:** Tasks are saved locally on the device using `shared_preferences`, so data is not lost when the app is closed.
*   **Notifications:** Reliable local notifications to remind users of upcoming tasks, with necessary permissions handled.
*   **State Management:** Provider for managing the application state.
*   **Statistics:** A dedicated screen showing task completion rates and motivational quotes.

## Current Plan

*   **Objective:** Address key issues of data loss, non-functional notifications, and add a new feature for user engagement.
    1.  **Fix Data Persistence:** Ensure tasks are saved when the app is closed.
    2.  **Fix Notifications:** Make sure reminders and alerts work correctly by requesting the necessary permissions.
    3.  **Add Motivation:** Create a statistics screen to track progress and motivate the user.

*   **Execution Steps:**

    *   **Phase 1: Implement Persistent Task Storage**
        1.  Add the `shared_preferences` package to `pubspec.yaml`.
        2.  Create a storage service to handle saving and loading tasks.
        3.  Integrate the service to load tasks when the app starts.
        4.  Modify task management logic to save the task list every time a task is added, edited, or deleted.

    *   **Phase 2: Fix the Notification System**
        1.  Add the `permission_handler` package to `pubspec.yaml`.
        2.  Implement a function to request notification permissions from the user when the app starts.
        3.  Review and refactor the notification scheduling service to ensure reliability.
        4.  Verify that notifications are correctly canceled when a task is completed or removed.

    *   **Phase 3: Build the Statistics & Motivation Screen**
        1.  Create a new screen widget named `statistics_screen.dart`.
        2.  Design the UI to display:
            *   Total number of completed tasks.
            *   Total number of pending tasks.
            *   A progress indicator showing the completion percentage.
            *   A section for motivational quotes.
        3.  Add a new item to the bottom navigation bar to navigate to the statistics screen.
