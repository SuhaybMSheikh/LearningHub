<%@ Page Title="Browse Lessons" Language="C#" MasterPageFile="~/Site.Master" AutoEventWireup="true" CodeFile="Browse.aspx.cs" Inherits="LearningHub.Public.Browse" %>

<asp:Content ID="HeadBrowse" ContentPlaceHolderID="HeadContent" runat="server">
    <style>
        .lesson-filters { display: flex; flex-wrap: wrap; gap: 8px; align-items: center; margin-bottom: 16px; }
        .lesson-filters input, .lesson-filters select { padding: 6px; }
        .lesson-list { width: 100%; border-collapse: collapse; }
        .lesson-list th, .lesson-list td { padding: 10px; border-bottom: 1px solid #ddd; text-align: left; }
    </style>
</asp:Content>

<asp:Content ID="BodyBrowse" ContentPlaceHolderID="MainContent" runat="server">
    <section>
        <h1>Browse Lessons</h1>
        <p>Explore lesson previews by topic. Students can sign in to read full lessons, take quizzes, and join discussions.</p>
        <div class="lesson-filters">
            <asp:Label runat="server" AssociatedControlID="txtSearch" Text="Search" />
            <asp:TextBox ID="txtSearch" runat="server" MaxLength="100" placeholder="Title or category" />
            <asp:Label runat="server" AssociatedControlID="ddlCategory" Text="Category" />
            <asp:DropDownList ID="ddlCategory" runat="server" />
            <asp:Button ID="btnSearch" runat="server" Text="Filter" OnClick="btnSearch_Click" />
        </div>
        <asp:Label ID="lblMessage" runat="server" />
        <asp:GridView ID="gvResources" runat="server" AutoGenerateColumns="false" CssClass="lesson-list"
            EmptyDataText="No lessons match your search.">
            <Columns>
                <asp:BoundField DataField="Title" HeaderText="Lesson" HtmlEncode="true" />
                <asp:BoundField DataField="CategoryName" HeaderText="Category" HtmlEncode="true" />
                <asp:BoundField DataField="Preview" HeaderText="Preview" HtmlEncode="true" />
                <asp:HyperLinkField Text="View preview" DataNavigateUrlFields="ResourceID"
                    DataNavigateUrlFormatString="~/Public/ResourceDetail.aspx?ResourceID={0}" />
            </Columns>
        </asp:GridView>
    </section>
</asp:Content>