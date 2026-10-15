<%@ Page Title="Discussion Board" Language="C#" MasterPageFile="~/Site.Master" AutoEventWireup="true" CodeFile="Discussion.aspx.cs" Inherits="LearningHub.Students.Discussion" %>

<asp:Content ID="BodyDiscussion" ContentPlaceHolderID="MainContent" runat="server">
    <section class="app-page">
        <p class="public-eyebrow">Learn together</p>
        <h1>Discussion Board</h1>
        <p>Choose a lesson to read its posts or start a discussion.</p>
        <asp:Label ID="lblMessage" runat="server" role="status" />
        <p><asp:Label runat="server" AssociatedControlID="ddlLesson" Text="Lesson" />
            <asp:DropDownList ID="ddlLesson" runat="server" AutoPostBack="true"
                OnSelectedIndexChanged="ddlLesson_SelectedIndexChanged" /></p>
        <h2>New post</h2>
        <p><asp:Label runat="server" AssociatedControlID="txtPost" Text="Your message" /><br />
            <asp:TextBox ID="txtPost" runat="server" TextMode="MultiLine" Rows="4" Width="550" MaxLength="2000" /></p>
        <p><asp:Button ID="btnPost" runat="server" Text="Post discussion" OnClick="btnPost_Click" /></p>
        <h2>Recent posts</h2>
        <asp:GridView ID="gvPosts" runat="server" AutoGenerateColumns="false" EmptyDataText="No discussions yet.">
            <Columns>
                <asp:BoundField DataField="LessonTitle" HeaderText="Lesson" HtmlEncode="true" />
                <asp:BoundField DataField="Preview" HeaderText="Post" HtmlEncode="true" />
                <asp:BoundField DataField="FullName" HeaderText="By" HtmlEncode="true" />
                <asp:BoundField DataField="DatePosted" HeaderText="Posted" DataFormatString="{0:yyyy-MM-dd}" HtmlEncode="false" />
                <asp:BoundField DataField="Replies" HeaderText="Replies" />
                <asp:HyperLinkField Text="Read and reply" DataNavigateUrlFields="PostID"
                    DataNavigateUrlFormatString="~/Students/PostDetail.aspx?PostID={0}" />
            </Columns>
        </asp:GridView>
    </section>
</asp:Content>
