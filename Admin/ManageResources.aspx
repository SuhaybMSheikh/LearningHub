<%@ Page Title="Manage Lessons" Language="C#" MasterPageFile="~/Site.Master" AutoEventWireup="true" CodeFile="ManageResources.aspx.cs" Inherits="LearningHub.Admin.ManageResources" %>

<asp:Content ID="BodyManageResources" ContentPlaceHolderID="MainContent" runat="server">
    <section class="app-page">
        <p class="public-eyebrow">Admin workspace</p>
        <h1>Manage Lessons</h1>
        <p><asp:HyperLink runat="server" NavigateUrl="~/Admin/ManageQuizzes.aspx">Manage quizzes and questions</asp:HyperLink></p>
        <p>Add categories first, then add lessons. Students can read the full lesson after signing in.</p>

        <h2>Categories</h2>
        <asp:Label ID="lblCategoryMessage" runat="server" role="status" />
        <asp:ValidationSummary runat="server" ValidationGroup="Category" />
        <p>
            <asp:Label runat="server" AssociatedControlID="txtCategoryName" Text="Category name" />
            <asp:TextBox ID="txtCategoryName" runat="server" MaxLength="100" />
            <asp:RequiredFieldValidator runat="server" ControlToValidate="txtCategoryName" ValidationGroup="Category" ErrorMessage="Enter a category name." Display="Dynamic" />
            <asp:RegularExpressionValidator runat="server" ControlToValidate="txtCategoryName" ValidationGroup="Category" ValidationExpression="^.{2,100}$" ErrorMessage="Use 2–100 characters." Display="Dynamic" />
            <asp:Button ID="btnSaveCategory" runat="server" Text="Add category" ValidationGroup="Category" OnClick="btnSaveCategory_Click" />
            <asp:Button ID="btnCancelCategory" runat="server" Text="Clear" CausesValidation="false" OnClick="btnCancelCategory_Click" />
        </p>
        <asp:GridView ID="gvCategories" runat="server" AutoGenerateColumns="false" DataKeyNames="CategoryID"
            EmptyDataText="No categories yet." OnSelectedIndexChanged="gvCategories_SelectedIndexChanged" OnRowDeleting="gvCategories_RowDeleting">
            <Columns>
                <asp:BoundField DataField="CategoryName" HeaderText="Category" HtmlEncode="true" />
                <asp:CommandField ShowSelectButton="true" SelectText="Edit" ShowDeleteButton="true" DeleteText="Delete" />
            </Columns>
        </asp:GridView>

        <h2>Lessons</h2>
        <asp:Label ID="lblResourceMessage" runat="server" role="status" />
        <asp:ValidationSummary runat="server" ValidationGroup="Resource" />
        <p>
            <asp:Label runat="server" AssociatedControlID="txtTitle" Text="Title" /><br />
            <asp:TextBox ID="txtTitle" runat="server" MaxLength="150" Width="400" />
            <asp:RequiredFieldValidator runat="server" ControlToValidate="txtTitle" ValidationGroup="Resource" ErrorMessage="Enter a lesson title." Display="Dynamic" />
        </p>
        <p>
            <asp:Label runat="server" AssociatedControlID="ddlResourceCategory" Text="Category" /><br />
            <asp:DropDownList ID="ddlResourceCategory" runat="server" />
            <asp:RequiredFieldValidator runat="server" ControlToValidate="ddlResourceCategory" InitialValue="" ValidationGroup="Resource" ErrorMessage="Choose a category." Display="Dynamic" />
        </p>
        <p>
            <asp:Label runat="server" AssociatedControlID="txtDescription" Text="Lesson content" /><br />
            <asp:TextBox ID="txtDescription" runat="server" TextMode="MultiLine" Rows="8" Width="600" />
            <asp:RequiredFieldValidator runat="server" ControlToValidate="txtDescription" ValidationGroup="Resource" ErrorMessage="Enter lesson content." Display="Dynamic" />
        </p>
        <p>
            <asp:Button ID="btnSaveResource" runat="server" Text="Add lesson" ValidationGroup="Resource" OnClick="btnSaveResource_Click" />
            <asp:Button ID="btnCancelResource" runat="server" Text="Clear" CausesValidation="false" OnClick="btnCancelResource_Click" />
        </p>
        <asp:GridView ID="gvResources" runat="server" AutoGenerateColumns="false" DataKeyNames="ResourceID"
            EmptyDataText="No lessons yet." OnSelectedIndexChanged="gvResources_SelectedIndexChanged" OnRowDeleting="gvResources_RowDeleting">
            <Columns>
                <asp:BoundField DataField="Title" HeaderText="Lesson" HtmlEncode="true" />
                <asp:BoundField DataField="CategoryName" HeaderText="Category" HtmlEncode="true" />
                <asp:BoundField DataField="DateCreated" HeaderText="Added" DataFormatString="{0:yyyy-MM-dd}" HtmlEncode="false" />
                <asp:CommandField ShowSelectButton="true" SelectText="Edit" ShowDeleteButton="true" DeleteText="Delete" />
            </Columns>
        </asp:GridView>
    </section>
</asp:Content>
