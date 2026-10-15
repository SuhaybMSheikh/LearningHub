<%@ Page Title="Meal Builder" Language="C#" MasterPageFile="~/Site.Master" AutoEventWireup="true" CodeFile="MealBuilder.aspx.cs" Inherits="LearningHub.Students.MealBuilder" %>

<asp:Content ID="MealBuilderContent" ContentPlaceHolderID="MainContent" runat="server">
    <section class="app-page">
        <p class="public-eyebrow">Plan a plate</p>
        <h1>Meal Builder</h1>
        <p>Choose foods and servings to build a plate. Totals update when you add or remove an item.</p>
        <asp:Label ID="lblMessage" runat="server" role="status" />

        <h2>Browse foods</h2>
        <p><asp:Label runat="server" AssociatedControlID="ddlFilter" Text="Category" />
            <asp:DropDownList ID="ddlFilter" runat="server" AutoPostBack="true" OnSelectedIndexChanged="ddlFilter_SelectedIndexChanged" /></p>
        <asp:GridView ID="gvFoods" runat="server" AutoGenerateColumns="false" EmptyDataText="No foods in this category.">
            <Columns>
                <asp:BoundField DataField="FoodName" HeaderText="Food" HtmlEncode="true" />
                <asp:BoundField DataField="CategoryName" HeaderText="Category" HtmlEncode="true" />
                <asp:BoundField DataField="ServingDescription" HeaderText="Serving" HtmlEncode="true" />
                <asp:BoundField DataField="Calories" HeaderText="kcal" DataFormatString="{0:0.##}" />
                <asp:BoundField DataField="ProteinGrams" HeaderText="Protein (g)" DataFormatString="{0:0.##}" />
                <asp:BoundField DataField="CarbsGrams" HeaderText="Carbs (g)" DataFormatString="{0:0.##}" />
                <asp:BoundField DataField="FatGrams" HeaderText="Fat (g)" DataFormatString="{0:0.##}" />
            </Columns>
        </asp:GridView>
        <p><asp:Label runat="server" AssociatedControlID="ddlFood" Text="Food to add" />
            <asp:DropDownList ID="ddlFood" runat="server" />
            <asp:Label runat="server" AssociatedControlID="txtServings" Text="Servings" />
            <asp:TextBox ID="txtServings" runat="server" Text="1" MaxLength="6" Width="60" />
            <asp:Button ID="btnAdd" runat="server" Text="Add to plate" OnClick="btnAdd_Click" /></p>
        <p>Use a positive serving amount up to 100, with at most two decimal places.</p>

        <h2>My plate</h2>
        <asp:GridView ID="gvPlate" runat="server" AutoGenerateColumns="false" DataKeyNames="FoodItemID"
            EmptyDataText="Your plate is empty." OnRowDeleting="gvPlate_RowDeleting">
            <Columns>
                <asp:BoundField DataField="FoodName" HeaderText="Food" HtmlEncode="true" />
                <asp:BoundField DataField="ServingDescription" HeaderText="Serving" HtmlEncode="true" />
                <asp:BoundField DataField="Servings" HeaderText="Quantity" DataFormatString="{0:0.##}" />
                <asp:BoundField DataField="Calories" HeaderText="kcal" DataFormatString="{0:0.##}" />
                <asp:BoundField DataField="ProteinGrams" HeaderText="Protein (g)" DataFormatString="{0:0.##}" />
                <asp:BoundField DataField="CarbsGrams" HeaderText="Carbs (g)" DataFormatString="{0:0.##}" />
                <asp:BoundField DataField="FatGrams" HeaderText="Fat (g)" DataFormatString="{0:0.##}" />
                <asp:CommandField ShowDeleteButton="true" DeleteText="Remove" CausesValidation="false" />
            </Columns>
        </asp:GridView>
        <p><strong>Totals:</strong>
            <asp:Label ID="lblCalories" runat="server" /> kcal;
            <asp:Label ID="lblProtein" runat="server" /> g protein;
            <asp:Label ID="lblCarbs" runat="server" /> g carbs;
            <asp:Label ID="lblFat" runat="server" /> g fat.</p>
        <p><strong>Compared with daily reference values:</strong>
            <asp:Label ID="lblDailyValues" runat="server" /></p>
        <p>These are general label references (2,000 kcal, 50 g protein, 275 g carbs, 78 g fat), not personal targets.
            <a href="https://www.fda.gov/food/nutrition-facts-label/daily-value-nutrition-and-supplement-facts-labels">FDA Daily Values</a></p>

        <h2>Save this plan</h2>
        <p><asp:Label runat="server" AssociatedControlID="txtPlanName" Text="Plan name" />
            <asp:TextBox ID="txtPlanName" runat="server" MaxLength="150" Width="300" />
            <asp:Button ID="btnSave" runat="server" Text="Save meal plan" OnClick="btnSave_Click" /></p>
        <p><asp:HyperLink runat="server" NavigateUrl="~/Students/MyMealPlans.aspx">View my saved plans</asp:HyperLink></p>
    </section>
</asp:Content>
