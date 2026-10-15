# Meal Builder and discussion management

Both admin areas follow the lesson management layout: a compact searchable table, contextual actions, and separate detail/edit screens. No database migration is needed for this change.

## Virtual Meal Builder

Open Admin → Manage Virtual Meal Builder. Search ingredients by name, filter by category, or use Reset. The table lists serving descriptions and calories, protein, carbohydrates and fat for each serving.

Add ingredient opens the ingredient editor. Choose an existing category or expand Create a new category; matching category names reuse the existing category. The category and ingredient save in one transaction. Edit opens the same form with current values. Nutrition values must be nonnegative and have at most two decimal places. Changes are immediately read by the student builder and existing saved plans.

The separate category management table has been removed. Ingredients referenced by saved plans cannot be deleted. Deletion confirmation and database checks protect against accidental deletion and concurrent use.

## Discussions

Open Admin → Manage Discussions. Filter by lesson and search post content, reply content or author names. Each row shows its lesson, author, date and reply count.

Review opens the complete post and its replies together. Delete reply removes only the selected reply from that thread. Delete thread removes the post and all replies in one transaction. Both actions require a browser confirmation. Moderation does not rewrite student-authored content or create posts on behalf of students.

## Verification

Tests/Test-AdminManagement.ps1 checks admin authorization, inline category creation, ingredient edits and student builder visibility, invalid nutrition, saved-plan deletion protection, discussion searching/review and reply/thread deletion. It creates uniquely named temporary records and removes them afterward. These tests consume identity values even when the test records are removed.
