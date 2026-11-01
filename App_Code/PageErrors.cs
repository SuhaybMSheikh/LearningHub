using System;
using System.Web.UI.WebControls;

namespace LearningHub
{
    // Used when a page cannot read its data (for example the database is busy or unavailable).
    // The error is logged and a short message is shown on the same page, so the menu and the rest
    // of the page stay usable instead of jumping to the general error page.
    public static class PageErrors
    {
        public const string LoadMessage = "We could not load this information right now. Please refresh the page in a moment.";
        public const string SaveMessage = "We could not save your changes right now. Please try again in a moment.";

        public static void ShowLoadError(Label label, Exception ex)
        {
            System.Diagnostics.Trace.TraceError("Page data could not be loaded: {0}", ex);
            label.Text = LoadMessage;
            label.Visible = true;
        }

        public static void ShowSaveError(Label label, Exception ex)
        {
            System.Diagnostics.Trace.TraceError("Page data could not be saved: {0}", ex);
            label.Text = SaveMessage;
            label.Visible = true;
        }
    }
}
