# Balanced Lunch Bowl: complete demo lesson

This sample is designed to show the current student lesson layout without changing application code. It contains four sections, two PNG illustrations, a 12-second silent MP4 and five quiz questions covering all supported types.

## Load the sample

Run from the repository root after configuring the database and running the migrations documented in Docs/Admin-Lesson-Guide.md and Docs/Admin-Quiz-Guide.md:

```powershell
./Samples/BalancedLunch/Load-Demo.ps1 -BaseUrl http://localhost:62441
```

Use the port shown by your own running website. The loader reads the connection string from Web.config; an optional ConnectionString parameter can override it. It creates one clearly marked demo and preserves existing lessons. Rerunning it preserves an existing demo and any edits rather than adding duplicates. It requires an Admin account. It does not create users, enrollments, submissions, meal plans or discussion posts.

The assets under this sample folder are ordinary project files that teammates can receive through Git. The loader copies them to the private App_Data/LessonMedia folder and creates their database references. Teammates still need to run the loader against their own database.

## View as a student

Sign in with a Student account and open Browse Lessons. Select **[Demo] Build a Balanced Lunch Bowl**, then Read the full lesson. An Admin account can edit this lesson through Manage Lessons / Topics; the application redirects Admin accounts away from Students pages.

Expected content order:

| Section | Block order | What it demonstrates |
|---|---|---|
| 1. Your campus lunch challenge | Text → image → text | Learning objectives, visual, reflection prompt |
| 2. Use a simple meal-planning guide | Text → video → text | Explanation, playable MP4, accessible transcript |
| 3. Make Aisha's lunch more varied | Image → text → text | A visual before the explanation, multiple text blocks |
| 4. Try it in the Virtual Meal Builder | Text → text | Practical instructions, discussion prompt, source |

The video is a silent montage of an empty, lightly filled, medium-filled and full bowl. It demonstrates media placement, not a filmed recipe or measured food-group proportions. The transcript is in the following text block. Images are illustrative, not nutrition labels or exact pictures of the described recipe.

## Quiz and answers

Each question has equal weight (20%). Short answers ignore surrounding spaces and case.

1. Bowl-planning guide works for bowls: **True**.
2. Add both protein and vegetables: **Option 2 — tofu, broccoli and carrots**.
3. Protein food in the example: **tofu**.
4. Where to check nutrition: **Option 3 — serving descriptions and Meal Builder totals**.
5. Picture gives exact calories: **False**.

Try one incorrect answer to see an 80% score. The activity asks students to save a plan named Campus Lunch Challenge and discuss one ingredient swap; those actions are intentionally left for the student to perform.

## Source and assets

Section 2 paraphrases [Health Canada's food guide plate](https://www.canada.ca/en/health-canada/services/food-guide/eating-support/cooking/make-healthy-meals-plate.html). The campus scenario and activity are original demo material.

The PNGs reuse the project's OpenAI-generated Meal Builder bowl artwork. The MP4 was assembled from the same four existing bowl images with H.264 encoding and no audio. It adds no external media dependencies. See Content/Images/MealBuilder/ATTRIBUTION.md for the original project asset notes.
