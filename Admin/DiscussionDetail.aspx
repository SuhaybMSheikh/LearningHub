<%@ Page Title="Review discussion" Language="C#" MasterPageFile="~/Site.Master" AutoEventWireup="true" CodeFile="DiscussionDetail.aspx.cs" Inherits="LearningHub.Admin.DiscussionDetail" %>
<asp:Content ID="Head" ContentPlaceHolderID="HeadContent" runat="server"><link href="../Content/Admin.css?v=6" rel="stylesheet" /></asp:Content>
<asp:Content ID="Body" ContentPlaceHolderID="MainContent" runat="server"><section class="app-page admin-workspace">
<a href="ManageDiscussions.aspx">&larr; Discussions</a><h1>Review discussion</h1><asp:Label ID="lblMessage" runat="server" role="status" />
<asp:Panel ID="pnlThread" runat="server" Visible="false"><h2><asp:Literal ID="litLesson" runat="server" Mode="Encode" /></h2>
<p><asp:Literal ID="litAuthor" runat="server" Mode="Encode" /></p><p class="discussion-content"><asp:Literal ID="litPost" runat="server" Mode="Encode" /></p>
<asp:Button ID="btnDelete" runat="server" Text="Delete thread and replies" OnClick="btnDelete_Click" OnClientClick="return confirm('Delete this entire thread and its replies? This cannot be undone.');" />
<h2>Replies</h2><asp:GridView ID="gvReplies" runat="server" AutoGenerateColumns="false" DataKeyNames="CommentID" EmptyDataText="No replies yet." OnRowDeleting="gvReplies_RowDeleting">
<Columns><asp:BoundField DataField="Content" HeaderText="Reply" ItemStyle-CssClass="discussion-content" /><asp:BoundField DataField="FullName" HeaderText="Author" /><asp:BoundField DataField="DatePosted" HeaderText="Posted" DataFormatString="{0:dd MMM yyyy HH:mm}" />
<asp:TemplateField HeaderText="Actions"><ItemTemplate><asp:LinkButton runat="server" CommandName="Delete" Text="Delete reply" OnClientClick="return confirm('Delete this reply? This cannot be undone.');" /></ItemTemplate></asp:TemplateField></Columns></asp:GridView>
</asp:Panel></section></asp:Content>