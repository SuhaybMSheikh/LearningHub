<%@ Page Title="Meal Plan Detail" Language="C#" MasterPageFile="~/Site.Master" AutoEventWireup="true" CodeFile="MealPlanDetail.aspx.cs" Inherits="LearningHub.Students.MealPlanDetail" %>

<asp:Content ID="MealPlanDetailContent" ContentPlaceHolderID="MainContent" runat="server">
    <section class="app-page">
        <p class="public-eyebrow">Your saved plan</p>
        <h1>Meal Plan Detail</h1>
        <asp:Label ID="lblMessage" runat="server" />
        <asp:Panel ID="pnlPlan" runat="server" Visible="false">
            <h2><asp:Literal ID="litPlanName" runat="server" Mode="Encode" /></h2>
            <p>Saved: <asp:Label ID="lblSaved" runat="server" /></p>
            <asp:GridView ID="gvItems" runat="server" AutoGenerateColumns="false" EmptyDataText="This plan has no foods.">
                <Columns>
                    <asp:BoundField DataField="FoodName" HeaderText="Food" HtmlEncode="true" />
                    <asp:BoundField DataField="ServingDescription" HeaderText="Serving" HtmlEncode="true" />
                    <asp:BoundField DataField="Servings" HeaderText="Quantity" DataFormatString="{0:0.##}" />
                    <asp:BoundField DataField="Calories" HeaderText="kcal" DataFormatString="{0:0.##}" />
                    <asp:BoundField DataField="ProteinGrams" HeaderText="Protein (g)" DataFormatString="{0:0.##}" />
                    <asp:BoundField DataField="CarbsGrams" HeaderText="Carbs (g)" DataFormatString="{0:0.##}" />
                    <asp:BoundField DataField="FatGrams" HeaderText="Fat (g)" DataFormatString="{0:0.##}" />
                </Columns>
            </asp:GridView>
            <p><strong>Totals when saved:</strong>
                <asp:Label ID="lblCalories" runat="server" /> kcal;
                <asp:Label ID="lblProtein" runat="server" /> g protein;
                <asp:Label ID="lblCarbs" runat="server" /> g carbs;
                <asp:Label ID="lblFat" runat="server" /> g fat.</p>
            <p><strong>Compared with daily reference values:</strong>
                <asp:Label ID="lblDailyValues" runat="server" /></p>
            <p>These general references are 2,000 kcal, 50 g protein, 275 g carbs, and 78 g fat.
                <a href="https://www.fda.gov/food/nutrition-facts-label/daily-value-nutrition-and-supplement-facts-labels">FDA Daily Values</a></p>
            <p><asp:Button ID="btnDelete" runat="server" Text="Delete this plan" CausesValidation="false" OnClick="btnDelete_Click"
                OnClientClick="return confirm('Delete this meal plan? This cannot be undone.');" /></p>
        </asp:Panel>
        <p><asp:HyperLink runat="server" NavigateUrl="~/Students/MyMealPlans.aspx">Back to my plans</asp:HyperLink></p>
    </section>
</asp:Content>
