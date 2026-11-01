<%@ Page Title="Virtual Meal Builder" Language="C#" MasterPageFile="~/Site.Master" AutoEventWireup="true" CodeFile="ManageFood.aspx.cs" Inherits="LearningHub.Admin.ManageFood" %>
<asp:Content ID="Head" ContentPlaceHolderID="HeadContent" runat="server"><link href="../Content/Admin.css?v=6" rel="stylesheet" /></asp:Content>
<asp:Content ID="Body" ContentPlaceHolderID="MainContent" runat="server"><section class="app-page admin-workspace lesson-library">
<a href="Dashboard.aspx">&larr; Admin dashboard</a><div class="lesson-library-heading"><h1>Virtual Meal Builder</h1></div>
<p>Manage ingredients, serving sizes and nutrition available in the student meal builder.</p>
<asp:Label ID="lblFoodMessage" runat="server" role="status" /><p><asp:Label ID="lblCount" runat="server" /></p>
<div class="lesson-library-filters"><div><asp:Label runat="server" AssociatedControlID="txtSearch" Text="Search ingredients" /><asp:TextBox ID="txtSearch" runat="server" MaxLength="150" /></div>
<div><asp:Label runat="server" AssociatedControlID="ddlCategory" Text="Category" /><asp:DropDownList ID="ddlCategory" runat="server" /></div>
<a class="admin-primary" href="AddIngredient.aspx">+ Add ingredient</a><asp:Button ID="btnFilter" runat="server" Text="Filter" OnClick="btnFilter_Click" /><a href="ManageFood.aspx">Reset</a><a href="ManageCategories.aspx">Manage categories</a></div>
        <asp:GridView ID="gvFoods" runat="server" AutoGenerateColumns="false" DataKeyNames="FoodItemID"
            EmptyDataText="No ingredients match your filters."
            OnRowDeleting="gvFoods_RowDeleting">
            <Columns>
                <asp:BoundField DataField="FoodName" HeaderText="Food" HtmlEncode="true" />
                <asp:BoundField DataField="CategoryName" HeaderText="Category" HtmlEncode="true" />
                <asp:BoundField DataField="ServingDescription" HeaderText="Serving" HtmlEncode="true" />
                <asp:BoundField DataField="Calories" HeaderText="kcal" DataFormatString="{0:0.##}" />
                <asp:BoundField DataField="ProteinGrams" HeaderText="Protein (g)" DataFormatString="{0:0.##}" />
                <asp:BoundField DataField="CarbsGrams" HeaderText="Carbs (g)" DataFormatString="{0:0.##}" />
                <asp:BoundField DataField="FatGrams" HeaderText="Fat (g)" DataFormatString="{0:0.##}" />
                <asp:TemplateField HeaderText="Actions"><ItemTemplate><asp:HyperLink runat="server" Text="Edit" NavigateUrl='<%# "~/Admin/AddIngredient.aspx?id="+Eval("FoodItemID") %>' /><asp:LinkButton runat="server" Text="Delete" CommandName="Delete" CausesValidation="false" OnClientClick="return confirm('Delete this ingredient? Ingredients used by saved plans cannot be deleted.');" /></ItemTemplate></asp:TemplateField>
            </Columns>
        </asp:GridView>
</section></asp:Content>