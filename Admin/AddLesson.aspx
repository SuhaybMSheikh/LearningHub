<%@ Page Title="Add lesson" Language="C#" MasterPageFile="~/Site.Master" AutoEventWireup="true" CodeFile="AddLesson.aspx.cs" Inherits="LearningHub.Admin.AddLesson" %>
<asp:Content ID="Head" ContentPlaceHolderID="HeadContent" runat="server">
    <link href="../Content/Admin.css?v=4" rel="stylesheet" />
</asp:Content>
<asp:Content ID="Body" ContentPlaceHolderID="MainContent" runat="server">
<section class="app-page admin-workspace">
    <a href="ManageResources.aspx">&larr; Manage lessons</a>
    <p class="public-eyebrow">LESSON STUDIO</p>
    <h1><asp:Literal ID="litHeading" runat="server" Text="Add lesson" /></h1>
    <p>Build a lesson section by section. Use the toolbox beside each section to add text boxes, images and videos in any order.</p>
    <p><asp:Label runat="server" AssociatedControlID="txtTitle" Text="Lesson title" /><br />
    <asp:TextBox ID="txtTitle" runat="server" MaxLength="150" /></p>
    <p><asp:Label runat="server" AssociatedControlID="ddlCategory" Text="Category" /><br />
    <asp:DropDownList ID="ddlCategory" runat="server" /></p>
    <details class="lesson-new-category">
        <summary>+ Create a new category</summary>
        <p><asp:Label runat="server" AssociatedControlID="txtNewCategory" Text="New category name" /><br />
        <asp:TextBox ID="txtNewCategory" runat="server" MaxLength="100" placeholder="e.g. Balanced Meals" /></p>
        <p class="lesson-category-help">Enter a new category instead of selecting one above. It will be created when you save the lesson.</p>
    </details>
    <p><asp:Label runat="server" AssociatedControlID="txtSummary" Text="Introduction / browse preview (optional)" /><br />
    <asp:TextBox ID="txtSummary" runat="server" TextMode="MultiLine" Rows="3" /></p>
    <h2>Lesson sections</h2>
    <p>Add, remove and reorder up to 30 sections, with up to 60 content blocks per section. Images and videos are optional. Images: JPEG/PNG, 20 MB each. Videos: MP4, up to 1,000 MB. Total uploads: 1,000 MB per save.</p>
    <p id="upload-message" role="alert" tabindex="-1" hidden></p>
    <div id="lesson-sections"></div>
    <button type="button" id="add-section">+ Add section</button>
    <input type="hidden" name="sectionOrder" id="section-order" />
    <p id="section-count" aria-live="polite"></p>
    <asp:Label ID="lblMessage" runat="server" role="alert" tabindex="-1" />
    <asp:Button ID="btnSave" runat="server" Text="Save lesson" OnClick="btnSave_Click" />
    <a href="ManageResources.aspx">Cancel</a>
    <script type="application/json" id="section-data"><asp:Literal ID="litSections" runat="server" /></script>
    <script src="../Scripts/lesson-editor.js?v=5"></script>
</section>
</asp:Content>
