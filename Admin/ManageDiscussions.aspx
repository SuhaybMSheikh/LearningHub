<%@ Page Title="Manage Discussions" Language="C#" MasterPageFile="~/Site.Master" AutoEventWireup="true" CodeFile="ManageDiscussions.aspx.cs" Inherits="LearningHub.Admin.ManageDiscussions" %>
<asp:Content ID="Head" ContentPlaceHolderID="HeadContent" runat="server"><link href="../Content/Admin.css?v=6" rel="stylesheet" /></asp:Content>
<asp:Content ID="Body" ContentPlaceHolderID="MainContent" runat="server"><section class="app-page admin-workspace lesson-library">
<a href="Dashboard.aspx">&larr; Admin dashboard</a><div class="lesson-library-heading"><h1>Discussions</h1></div>
<p>Review student conversations and moderate posts and replies in their thread.</p><asp:Label ID="lblMessage" runat="server" role="status" /><p><asp:Label ID="lblCount" runat="server" /></p>
<div class="lesson-library-filters"><div><asp:Label runat="server" AssociatedControlID="txtSearch" Text="Search discussions" /><asp:TextBox ID="txtSearch" runat="server" MaxLength="150" placeholder="Post, reply or author" /></div>
<div><asp:Label runat="server" AssociatedControlID="ddlLesson" Text="Lesson" /><asp:DropDownList ID="ddlLesson" runat="server" /></div>
<asp:Button ID="btnFilter" runat="server" Text="Filter" OnClick="btnFilter_Click" /><a href="ManageDiscussions.aspx">Reset</a></div>
<asp:GridView ID="gvPosts" runat="server" AutoGenerateColumns="false" DataKeyNames="PostID" EmptyDataText="No discussions match your filters." OnRowDeleting="gvPosts_RowDeleting">
<Columns><asp:BoundField DataField="Preview" HeaderText="Discussion" /><asp:BoundField DataField="LessonTitle" HeaderText="Lesson" /><asp:BoundField DataField="FullName" HeaderText="Author" /><asp:BoundField DataField="Replies" HeaderText="Replies" /><asp:BoundField DataField="DatePosted" HeaderText="Posted" DataFormatString="{0:dd MMM yyyy}" />
<asp:TemplateField HeaderText="Actions"><ItemTemplate><asp:HyperLink runat="server" Text="Review" NavigateUrl='<%# "~/Admin/DiscussionDetail.aspx?id="+Eval("PostID") %>' />
<asp:LinkButton runat="server" CommandName="Delete" Text="Delete thread" OnClientClick="return confirm('Delete this post and all its replies? This cannot be undone.');" /></ItemTemplate></asp:TemplateField></Columns></asp:GridView>
</section></asp:Content>