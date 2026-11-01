<%@ Page Title="Manage Users" Language="C#" MasterPageFile="~/Site.Master" AutoEventWireup="true" CodeFile="ManageUsers.aspx.cs" Inherits="LearningHub.Admin.ManageUsers" %>

<asp:Content ID="BodyManageUsers" ContentPlaceHolderID="MainContent" runat="server">
    <section class="app-page">
        <p class="public-eyebrow">Admin workspace</p>
        <h1>Manage Users</h1>
        <p>Review accounts and change a selected user's role. Accounts with activity stay in place so their lessons and results remain readable.</p>
        <asp:Label ID="lblMessage" runat="server" role="status" />
        <asp:Panel ID="pnlRole" runat="server" Visible="false">
            <p>Selected user: <strong><asp:Literal ID="litSelected" runat="server" Mode="Encode" /></strong></p>
            <p><asp:Label runat="server" AssociatedControlID="ddlRole" Text="Role" />
                <asp:DropDownList ID="ddlRole" runat="server">
                    <asp:ListItem Text="Student" Value="Student" />
                    <asp:ListItem Text="Admin" Value="Admin" />
                </asp:DropDownList>
                <asp:Button ID="btnSaveRole" runat="server" Text="Save role" OnClick="btnSaveRole_Click" />
                <asp:Button ID="btnClear" runat="server" Text="Cancel" CausesValidation="false" OnClick="btnClear_Click" /></p>
        </asp:Panel>
        <asp:GridView ID="gvUsers" runat="server" AutoGenerateColumns="false" DataKeyNames="UserID"
            EmptyDataText="No users yet." OnSelectedIndexChanged="gvUsers_SelectedIndexChanged"
            OnRowDeleting="gvUsers_RowDeleting">
            <Columns>
                <asp:BoundField DataField="UserID" HeaderText="ID" HtmlEncode="true" />
                <asp:BoundField DataField="FullName" HeaderText="Name" HtmlEncode="true" />
                <asp:BoundField DataField="Email" HeaderText="Email" HtmlEncode="true" />
                <asp:BoundField DataField="EmailStatus" HeaderText="Email status" HtmlEncode="true" />
                <asp:BoundField DataField="Role" HeaderText="Role" HtmlEncode="true" />
                <asp:BoundField DataField="DateRegistered" HeaderText="Joined" DataFormatString="{0:yyyy-MM-dd}" HtmlEncode="false" />
                <asp:CommandField ShowSelectButton="true" SelectText="Change role" CausesValidation="false" />
                <%-- A TemplateField (not CommandField) so the Delete link can ask for confirmation first. --%>
                <asp:TemplateField HeaderText="">
                    <ItemTemplate>
                        <asp:LinkButton runat="server" CommandName="Delete" Text="Delete" CausesValidation="false"
                            OnClientClick="return confirm('Delete this user? This cannot be undone.');" />
                    </ItemTemplate>
                </asp:TemplateField>
            </Columns>
        </asp:GridView>
    </section>
</asp:Content>
