<%@ Page Title="Manage categories" Language="C#" MasterPageFile="~/Site.Master" AutoEventWireup="true" CodeFile="ManageCategories.aspx.cs" Inherits="LearningHub.Admin.ManageCategories" %>
<asp:Content ID="Head" ContentPlaceHolderID="HeadContent" runat="server"><link href="../Content/Admin.css?v=6" rel="stylesheet" /></asp:Content>
<asp:Content ID="Body" ContentPlaceHolderID="MainContent" runat="server">
<section class="app-page admin-workspace">
    <a href="Dashboard.aspx">&larr; Admin dashboard</a>
    <h1>Categories</h1>
    <p>Add, rename or delete the categories that group lessons and meal-builder foods. A category that is still used cannot be deleted.</p>
    <asp:Label ID="lblMessage" runat="server" role="status" />

    <h2>Lesson categories</h2>
    <p><asp:Label runat="server" AssociatedControlID="txtNewLessonCategory" Text="New lesson category" /><br />
        <asp:TextBox ID="txtNewLessonCategory" runat="server" MaxLength="100" />
        <asp:Button ID="btnAddLessonCategory" runat="server" Text="Add category" ValidationGroup="LessonCategory" OnClick="btnAddLessonCategory_Click" />
        <asp:RequiredFieldValidator runat="server" ControlToValidate="txtNewLessonCategory" ValidationGroup="LessonCategory"
            ErrorMessage="Enter a category name." Display="Dynamic" /></p>
    <asp:GridView ID="gvLessonCategories" runat="server" AutoGenerateColumns="false" DataKeyNames="CategoryID"
        EmptyDataText="No lesson categories yet."
        OnRowEditing="gvLessonCategories_RowEditing" OnRowCancelingEdit="gvLessonCategories_RowCancelingEdit"
        OnRowUpdating="gvLessonCategories_RowUpdating" OnRowDeleting="gvLessonCategories_RowDeleting">
        <Columns>
            <asp:TemplateField HeaderText="Category">
                <ItemTemplate><%#: Eval("CategoryName") %></ItemTemplate>
                <EditItemTemplate><asp:TextBox ID="txtName" runat="server" MaxLength="100" Text='<%# Bind("CategoryName") %>' /></EditItemTemplate>
            </asp:TemplateField>
            <asp:BoundField DataField="UsedBy" HeaderText="Lessons" ReadOnly="true" />
            <asp:TemplateField HeaderText="Actions">
                <ItemTemplate>
                    <asp:LinkButton runat="server" CommandName="Edit" Text="Rename" CausesValidation="false" />
                    <asp:LinkButton runat="server" CommandName="Delete" Text="Delete" CausesValidation="false"
                        OnClientClick="return confirm('Delete this lesson category?');" />
                </ItemTemplate>
                <EditItemTemplate>
                    <asp:LinkButton runat="server" CommandName="Update" Text="Save" CausesValidation="false" />
                    <asp:LinkButton runat="server" CommandName="Cancel" Text="Cancel" CausesValidation="false" />
                </EditItemTemplate>
            </asp:TemplateField>
        </Columns>
    </asp:GridView>

    <h2>Food categories</h2>
    <p><asp:Label runat="server" AssociatedControlID="txtNewFoodCategory" Text="New food category" /><br />
        <asp:TextBox ID="txtNewFoodCategory" runat="server" MaxLength="100" />
        <asp:Button ID="btnAddFoodCategory" runat="server" Text="Add category" ValidationGroup="FoodCategory" OnClick="btnAddFoodCategory_Click" />
        <asp:RequiredFieldValidator runat="server" ControlToValidate="txtNewFoodCategory" ValidationGroup="FoodCategory"
            ErrorMessage="Enter a category name." Display="Dynamic" /></p>
    <asp:GridView ID="gvFoodCategories" runat="server" AutoGenerateColumns="false" DataKeyNames="FoodCategoryID"
        EmptyDataText="No food categories yet."
        OnRowEditing="gvFoodCategories_RowEditing" OnRowCancelingEdit="gvFoodCategories_RowCancelingEdit"
        OnRowUpdating="gvFoodCategories_RowUpdating" OnRowDeleting="gvFoodCategories_RowDeleting">
        <Columns>
            <asp:TemplateField HeaderText="Category">
                <ItemTemplate><%#: Eval("CategoryName") %></ItemTemplate>
                <EditItemTemplate><asp:TextBox ID="txtName" runat="server" MaxLength="100" Text='<%# Bind("CategoryName") %>' /></EditItemTemplate>
            </asp:TemplateField>
            <asp:BoundField DataField="UsedBy" HeaderText="Foods" ReadOnly="true" />
            <asp:TemplateField HeaderText="Actions">
                <ItemTemplate>
                    <asp:LinkButton runat="server" CommandName="Edit" Text="Rename" CausesValidation="false" />
                    <asp:LinkButton runat="server" CommandName="Delete" Text="Delete" CausesValidation="false"
                        OnClientClick="return confirm('Delete this food category?');" />
                </ItemTemplate>
                <EditItemTemplate>
                    <asp:LinkButton runat="server" CommandName="Update" Text="Save" CausesValidation="false" />
                    <asp:LinkButton runat="server" CommandName="Cancel" Text="Cancel" CausesValidation="false" />
                </EditItemTemplate>
            </asp:TemplateField>
        </Columns>
    </asp:GridView>
</section>
</asp:Content>
