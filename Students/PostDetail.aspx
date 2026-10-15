<%@ Page Title="Discussion Post" Language="C#" MasterPageFile="~/Site.Master" AutoEventWireup="true" CodeFile="PostDetail.aspx.cs" Inherits="LearningHub.Students.PostDetail" %>

<asp:Content ID="BodyPostDetail" ContentPlaceHolderID="MainContent" runat="server">
    <section class="app-page">
        <p class="public-eyebrow">Learn together</p>
        <h1>Discussion Post</h1>
        <asp:Label ID="lblMessage" runat="server" role="status" />
        <asp:Panel ID="pnlPost" runat="server" Visible="false">
            <h2><asp:Literal ID="litLesson" runat="server" Mode="Encode" /></h2>
            <p>Posted by <asp:Literal ID="litAuthor" runat="server" Mode="Encode" /> on
               <asp:Label ID="lblDate" runat="server" /></p>
            <p style="white-space: pre-wrap"><asp:Literal ID="litContent" runat="server" Mode="Encode" /></p>
            <h2>Replies</h2>
            <asp:GridView ID="gvComments" runat="server" AutoGenerateColumns="false" EmptyDataText="No replies yet.">
                <Columns>
                    <asp:BoundField DataField="FullName" HeaderText="By" HtmlEncode="true" />
                    <asp:BoundField DataField="Content" HeaderText="Reply" HtmlEncode="true" />
                    <asp:BoundField DataField="DatePosted" HeaderText="Posted" DataFormatString="{0:yyyy-MM-dd HH:mm}" HtmlEncode="false" />
                </Columns>
            </asp:GridView>
            <h3>Add a reply</h3>
            <p><asp:Label runat="server" AssociatedControlID="txtReply" Text="Your reply" /><br />
                <asp:TextBox ID="txtReply" runat="server" TextMode="MultiLine" Rows="3" Width="550" MaxLength="1000" /></p>
            <p><asp:Button ID="btnReply" runat="server" Text="Post reply" OnClick="btnReply_Click" /></p>
        </asp:Panel>
        <p><asp:HyperLink ID="hlBack" runat="server" NavigateUrl="~/Students/Discussion.aspx">Back to discussions</asp:HyperLink></p>
    </section>
</asp:Content>
