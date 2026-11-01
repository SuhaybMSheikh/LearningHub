<%@ Page Title="Manage Lessons / Topics" Language="C#" MasterPageFile="~/Site.Master" AutoEventWireup="true" CodeFile="ManageResources.aspx.cs" Inherits="LearningHub.Admin.ManageResources" %>
<asp:Content ID="ResourcesHead" ContentPlaceHolderID="HeadContent" runat="server"><link href="../Content/Admin.css?v=3" rel="stylesheet" /></asp:Content>
<asp:Content ID="BodyManageResources" ContentPlaceHolderID="MainContent" runat="server">
<section class="app-page admin-workspace lesson-library">
    <a href="Dashboard.aspx">&larr; Admin dashboard</a>
    <div class="lesson-library-heading"><h1>Lessons / Topics</h1></div>
    <p class="lesson-library-count"><asp:Label ID="lblLessonCount" runat="server" /></p>
    <asp:Label ID="lblResourceMessage" runat="server" role="status" />
    <div class="lesson-library-filters">
        <div><asp:Label runat="server" AssociatedControlID="txtSearch" Text="Search lessons" /><asp:TextBox ID="txtSearch" runat="server" MaxLength="150" placeholder="Search by lesson title" /></div>
        <div><asp:Label runat="server" AssociatedControlID="ddlFilterCategory" Text="Category" /><asp:DropDownList ID="ddlFilterCategory" runat="server" /></div>
        <a class="admin-primary" href="AddLesson.aspx">+ Add lesson</a>
        <asp:Button ID="btnFilter" runat="server" Text="Filter" OnClick="btnFilter_Click" CausesValidation="false" />
        <a href="ManageResources.aspx">Reset</a>
        <a href="ManageCategories.aspx">Manage categories</a>
    </div>
    <asp:GridView ID="gvResources" runat="server" AutoGenerateColumns="false" DataKeyNames="ResourceID" GridLines="None"
        EmptyDataText="No lessons found. Add a lesson or change your filters." OnRowDeleting="gvResources_RowDeleting">
        <Columns>
            <%-- TemplateField + <%#: so the title is HTML-encoded (HyperLinkField does not encode its text). --%>
            <asp:TemplateField HeaderText="Lesson title"><ItemTemplate>
                <asp:HyperLink runat="server" NavigateUrl='<%# "~/Admin/AddLesson.aspx?id=" + Eval("ResourceID") %>' Text='<%#: Eval("Title") %>' />
            </ItemTemplate></asp:TemplateField>
            <asp:BoundField DataField="CategoryName" HeaderText="Category" />
            <asp:BoundField DataField="DateCreated" HeaderText="Created" DataFormatString="{0:dd MMM yyyy}" />
            <asp:TemplateField HeaderText="Quiz"><ItemTemplate>
                <asp:HyperLink runat="server" Text='<%# Eval("QuizID") == DBNull.Value ? "Add Quiz" : "Manage Quiz" %>'
                    NavigateUrl='<%# Eval("QuizID") == DBNull.Value ? "~/Admin/AddQuiz.aspx?LessonID=" + Eval("ResourceID") : "~/Admin/AddQuiz.aspx?id=" + Eval("QuizID") %>' />
            </ItemTemplate></asp:TemplateField>
            <asp:TemplateField HeaderText="Actions"><ItemTemplate>
                <asp:HyperLink runat="server" NavigateUrl='<%# "~/Admin/AddLesson.aspx?id=" + Eval("ResourceID") %>' Text="Edit" />
                <asp:LinkButton runat="server" CommandName="Delete" Text="Delete" CausesValidation="false" OnClientClick="return confirm('Delete this lesson, its sections and its quiz (including students\' quiz results)? This cannot be undone.');" />
            </ItemTemplate></asp:TemplateField>
        </Columns>
    </asp:GridView>
</section>
</asp:Content>
