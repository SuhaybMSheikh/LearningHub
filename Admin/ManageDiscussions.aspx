<%@ Page Title="Manage Discussions" Language="C#" MasterPageFile="~/Site.Master" AutoEventWireup="true" CodeFile="ManageDiscussions.aspx.cs" Inherits="LearningHub.Admin.ManageDiscussions" %>

<asp:Content ID="BodyManageDiscussions" ContentPlaceHolderID="MainContent" runat="server">
    <section class="app-page">
        <p class="public-eyebrow">Admin workspace</p>
        <h1>Manage Discussions</h1>
        <p>Remove posts or replies that should not remain on the board.</p>
        <asp:Label ID="lblMessage" runat="server" role="status" />
        <h2>Posts</h2>
        <asp:GridView ID="gvPosts" runat="server" AutoGenerateColumns="false" DataKeyNames="PostID"
            EmptyDataText="No posts yet." OnRowDeleting="gvPosts_RowDeleting">
            <Columns>
                <asp:BoundField DataField="LessonTitle" HeaderText="Lesson" HtmlEncode="true" />
                <asp:BoundField DataField="Preview" HeaderText="Post" HtmlEncode="true" />
                <asp:BoundField DataField="FullName" HeaderText="By" HtmlEncode="true" />
                <asp:CommandField ShowDeleteButton="true" DeleteText="Delete post and replies" CausesValidation="false" />
            </Columns>
        </asp:GridView>
        <h2>Replies</h2>
        <asp:GridView ID="gvComments" runat="server" AutoGenerateColumns="false" DataKeyNames="CommentID"
            EmptyDataText="No replies yet." OnRowDeleting="gvComments_RowDeleting">
            <Columns>
                <asp:BoundField DataField="Preview" HeaderText="Reply" HtmlEncode="true" />
                <asp:BoundField DataField="FullName" HeaderText="By" HtmlEncode="true" />
                <asp:CommandField ShowDeleteButton="true" DeleteText="Delete reply" CausesValidation="false" />
            </Columns>
        </asp:GridView>
    </section>
</asp:Content>
