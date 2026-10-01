<%@ Page Title="Lesson Preview" Language="C#" MasterPageFile="~/Site.Master" AutoEventWireup="true" CodeFile="ResourceDetail.aspx.cs" Inherits="LearningHub.Public.ResourceDetail" %>

<asp:Content ID="BodyResourceDetail" ContentPlaceHolderID="MainContent" runat="server">
    <section>
        <asp:Panel ID="pnlLesson" runat="server" Visible="false">
            <h1><asp:Literal ID="litTitle" runat="server" Mode="Encode" /></h1>
            <p><strong>Category:</strong> <asp:Literal ID="litCategory" runat="server" Mode="Encode" /></p>
            <p style="white-space: pre-wrap"><asp:Literal ID="litPreview" runat="server" Mode="Encode" /></p>
            <asp:Panel ID="pnlGuest" runat="server" Visible="false">
                <p>Want to read the full lesson, take its quiz, and join the discussion? <asp:HyperLink runat="server" NavigateUrl="~/Account/Register.aspx">Create an account</asp:HyperLink>
                    or <asp:HyperLink runat="server" NavigateUrl="~/Account/Login.aspx">sign in</asp:HyperLink>.</p>
            </asp:Panel>
            <asp:Panel ID="pnlStudent" runat="server" Visible="false">
                <p><asp:HyperLink ID="hlReadLesson" runat="server">Read the full lesson</asp:HyperLink></p>
            </asp:Panel>
        </asp:Panel>
        <asp:Label ID="lblMessage" runat="server" />
        <p><asp:HyperLink runat="server" NavigateUrl="~/Public/Browse.aspx">Back to lessons</asp:HyperLink></p>
    </section>
</asp:Content>