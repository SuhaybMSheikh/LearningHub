<%@ Page Title="Browse Resources" Language="C#" MasterPageFile="~/Site.Master" AutoEventWireup="true" CodeFile="Browse.aspx.cs" Inherits="LearningHub.Public.Browse" %>

<asp:Content ID="HeadBrowse" ContentPlaceHolderID="HeadContent" runat="server">
</asp:Content>

<asp:Content ID="BodyBrowse" ContentPlaceHolderID="MainContent" runat="server">
    <!-- Owner: Member A -->
    <h2>Browse Resources</h2>

    <asp:TextBox ID="txtSearch" runat="server" placeholder="Search resources..." /><br />
    <asp:Button ID="btnSearch" runat="server" Text="Search" OnClick="btnSearch_Click" /><br /><br />

    <asp:GridView ID="gvResources" runat="server" AutoGenerateColumns="false" DataKeyNames="ResourceID">
        <Columns>
            <asp:BoundField DataField="Title" HeaderText="Title" />
            <asp:BoundField DataField="CategoryName" HeaderText="Category" />
            <asp:HyperLinkField DataTextField="Title" Text="View"
                DataNavigateUrlFields="ResourceID"
                DataNavigateUrlFormatString="~/Public/ResourceDetail.aspx?ResourceID={0}" />
        </Columns>
    </asp:GridView>
</asp:Content>
