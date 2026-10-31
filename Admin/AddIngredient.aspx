<%@ Page Title="Ingredient editor" Language="C#" MasterPageFile="~/Site.Master" AutoEventWireup="true" CodeFile="AddIngredient.aspx.cs" Inherits="LearningHub.Admin.AddIngredient" %>
<asp:Content ID="Head" ContentPlaceHolderID="HeadContent" runat="server"><link href="../Content/Admin.css?v=6" rel="stylesheet" /></asp:Content>
<asp:Content ID="Body" ContentPlaceHolderID="MainContent" runat="server">
<section class="app-page admin-workspace">
<a href="ManageFood.aspx">&larr; Virtual Meal Builder</a>
<h1><asp:Literal ID="litHeading" runat="server" Text="Add ingredient" /></h1>
<p>Enter nutrition values for one serving of the size shown. Changes appear in the student meal builder.</p>
<details class="lesson-new-category"><summary>+ Create a new category</summary><p><asp:Label runat="server" AssociatedControlID="txtNewCategory" Text="New category name" /><br /><asp:TextBox ID="txtNewCategory" runat="server" MaxLength="100" /></p><p>Use this instead of selecting an existing category. The category is created when the ingredient is saved.</p></details>
<asp:Label ID="lblFoodMessage" runat="server" role="alert" tabindex="-1" />
<asp:ValidationSummary runat="server" ValidationGroup="Food" />
        <p><asp:Label runat="server" AssociatedControlID="ddlCategory" Text="Category" /><br />
            <asp:DropDownList ID="ddlCategory" runat="server" />
</p>
        <p><asp:Label runat="server" AssociatedControlID="ddlBuilderSection" Text="Meal builder section" /><br />
            <asp:DropDownList ID="ddlBuilderSection" runat="server">
                <asp:ListItem Value="1" Text="Base (one per meal, sets plate, bowl or sandwich)" />
                <asp:ListItem Value="2" Text="Main ingredients" Selected="True" />
                <asp:ListItem Value="3" Text="Toppings &amp; sides" />
            </asp:DropDownList></p>
        <p><asp:Label runat="server" AssociatedControlID="ddlServedIn" Text="Served in (base ingredients only)" /><br />
            <asp:DropDownList ID="ddlServedIn" runat="server">
                <asp:ListItem Value="" Text="Not a base" />
                <asp:ListItem Value="Plate" Text="Plate" />
                <asp:ListItem Value="Bowl" Text="Bowl" />
                <asp:ListItem Value="Sandwich" Text="Sandwich (bread on a plate)" />
            </asp:DropDownList></p>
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
<a href="ManageFood.aspx">Cancel</a>
</section></asp:Content>
