<%@ Page Title="Manage Food" Language="C#" MasterPageFile="~/Site.Master" AutoEventWireup="true" CodeFile="ManageFood.aspx.cs" Inherits="LearningHub.Admin.ManageFood" %>

<asp:Content ID="BodyManageFood" ContentPlaceHolderID="MainContent" runat="server">
    <section class="app-page">
        <p class="public-eyebrow">Admin workspace</p>
        <h1>Manage Food</h1>
        <p>Enter nutrition values for one serving of the size shown. Sample foods use 100 g servings.</p>

        <h2>Food categories</h2>
        <asp:Label ID="lblCategoryMessage" runat="server" role="status" />
        <p><asp:Label runat="server" AssociatedControlID="txtCategoryName" Text="Category name" /><br />
            <asp:TextBox ID="txtCategoryName" runat="server" MaxLength="100" />
            <asp:RequiredFieldValidator runat="server" ControlToValidate="txtCategoryName" ValidationGroup="Category"
                ErrorMessage="Enter a category name." Display="Dynamic" />
            <asp:Button ID="btnSaveCategory" runat="server" Text="Add category" ValidationGroup="Category" OnClick="btnSaveCategory_Click" />
            <asp:Button ID="btnClearCategory" runat="server" Text="Clear" CausesValidation="false" OnClick="btnClearCategory_Click" /></p>
        <asp:GridView ID="gvCategories" runat="server" AutoGenerateColumns="false" DataKeyNames="FoodCategoryID"
            EmptyDataText="No food categories yet." OnSelectedIndexChanged="gvCategories_SelectedIndexChanged"
            OnRowDeleting="gvCategories_RowDeleting">
            <Columns>
                <asp:BoundField DataField="CategoryName" HeaderText="Category" HtmlEncode="true" />
                <asp:CommandField ShowSelectButton="true" SelectText="Edit" ShowDeleteButton="true" DeleteText="Delete" CausesValidation="false" />
            </Columns>
        </asp:GridView>

        <h2>Food items</h2>
        <asp:Label ID="lblFoodMessage" runat="server" role="status" />
        <p><asp:Label runat="server" AssociatedControlID="ddlCategory" Text="Category" /><br />
            <asp:DropDownList ID="ddlCategory" runat="server" />
            <asp:RequiredFieldValidator runat="server" ControlToValidate="ddlCategory" InitialValue=""
                ValidationGroup="Food" ErrorMessage="Choose a category." Display="Dynamic" /></p>
        <p><asp:Label runat="server" AssociatedControlID="txtFoodName" Text="Food name" /><br />
            <asp:TextBox ID="txtFoodName" runat="server" MaxLength="150" Width="350" />
            <asp:RequiredFieldValidator runat="server" ControlToValidate="txtFoodName" ValidationGroup="Food"
                ErrorMessage="Enter a food name." Display="Dynamic" /></p>
        <p><asp:Label runat="server" AssociatedControlID="txtServing" Text="Serving description (for example, 100 g)" /><br />
            <asp:TextBox ID="txtServing" runat="server" MaxLength="100" Text="100 g" />
            <asp:RequiredFieldValidator runat="server" ControlToValidate="txtServing" ValidationGroup="Food"
                ErrorMessage="Enter a serving description." Display="Dynamic" /></p>
        <p><asp:Label runat="server" AssociatedControlID="txtCalories" Text="Calories (kcal)" /><br />
            <asp:TextBox ID="txtCalories" runat="server" MaxLength="10" /></p>
        <p><asp:Label runat="server" AssociatedControlID="txtProtein" Text="Protein (g)" /><br />
            <asp:TextBox ID="txtProtein" runat="server" MaxLength="10" /></p>
        <p><asp:Label runat="server" AssociatedControlID="txtCarbs" Text="Carbohydrates (g)" /><br />
            <asp:TextBox ID="txtCarbs" runat="server" MaxLength="10" /></p>
        <p><asp:Label runat="server" AssociatedControlID="txtFat" Text="Fat (g)" /><br />
            <asp:TextBox ID="txtFat" runat="server" MaxLength="10" /></p>
        <p>Use a decimal point for fractions (for example, 1.5) and at most two decimal places.</p>
        <p><asp:Button ID="btnSaveFood" runat="server" Text="Add food" ValidationGroup="Food" OnClick="btnSaveFood_Click" />
            <asp:Button ID="btnClearFood" runat="server" Text="Clear" CausesValidation="false" OnClick="btnClearFood_Click" /></p>
        <asp:GridView ID="gvFoods" runat="server" AutoGenerateColumns="false" DataKeyNames="FoodItemID"
            EmptyDataText="No food items yet." OnSelectedIndexChanged="gvFoods_SelectedIndexChanged"
            OnRowDeleting="gvFoods_RowDeleting">
            <Columns>
                <asp:BoundField DataField="FoodName" HeaderText="Food" HtmlEncode="true" />
                <asp:BoundField DataField="CategoryName" HeaderText="Category" HtmlEncode="true" />
                <asp:BoundField DataField="ServingDescription" HeaderText="Serving" HtmlEncode="true" />
                <asp:BoundField DataField="Calories" HeaderText="kcal" DataFormatString="{0:0.##}" />
                <asp:BoundField DataField="ProteinGrams" HeaderText="Protein (g)" DataFormatString="{0:0.##}" />
                <asp:BoundField DataField="CarbsGrams" HeaderText="Carbs (g)" DataFormatString="{0:0.##}" />
                <asp:BoundField DataField="FatGrams" HeaderText="Fat (g)" DataFormatString="{0:0.##}" />
                <asp:CommandField ShowSelectButton="true" SelectText="Edit" ShowDeleteButton="true" DeleteText="Delete" CausesValidation="false" />
            </Columns>
        </asp:GridView>
        <p><asp:HyperLink runat="server" NavigateUrl="~/Admin/Dashboard.aspx">Back to Admin Dashboard</asp:HyperLink></p>
    </section>
</asp:Content>
