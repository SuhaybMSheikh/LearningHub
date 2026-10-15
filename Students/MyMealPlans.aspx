<%@ Page Title="My Meal Plans" Language="C#" MasterPageFile="~/Site.Master" AutoEventWireup="true" CodeFile="MyMealPlans.aspx.cs" Inherits="LearningHub.Students.MyMealPlans" %>

<asp:Content ID="MyMealPlansContent" ContentPlaceHolderID="MainContent" runat="server">
    <section class="app-page">
        <p class="public-eyebrow">Plan for the week</p>
        <h1>My Meal Plans</h1>
        <p>Saved plans use the current nutrition values for each food.</p>
        <asp:GridView ID="gvPlans" runat="server" AutoGenerateColumns="false" EmptyDataText="You have no saved meal plans yet.">
            <Columns>
                <asp:BoundField DataField="PlanName" HeaderText="Plan" HtmlEncode="true" />
                <asp:BoundField DataField="DateCreated" HeaderText="Saved" DataFormatString="{0:yyyy-MM-dd HH:mm}" HtmlEncode="false" />
                <asp:BoundField DataField="ItemCount" HeaderText="Foods" />
                <asp:BoundField DataField="Calories" HeaderText="Current kcal" DataFormatString="{0:0.##}" />
                <asp:HyperLinkField Text="View" DataNavigateUrlFields="MealPlanID"
                    DataNavigateUrlFormatString="~/Students/MealPlanDetail.aspx?MealPlanID={0}" />
            </Columns>
        </asp:GridView>
        <p><asp:HyperLink runat="server" NavigateUrl="~/Students/MealBuilder.aspx">Build another plan</asp:HyperLink></p>
    </section>
</asp:Content>
