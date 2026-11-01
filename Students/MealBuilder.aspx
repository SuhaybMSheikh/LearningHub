<%@ Page Title="Meal Builder" Language="C#" MasterPageFile="~/Site.Master" AutoEventWireup="true" CodeFile="MealBuilder.aspx.cs" Inherits="LearningHub.Students.MealBuilder" %>

<asp:Content ID="MealBuilderHead" ContentPlaceHolderID="HeadContent" runat="server">
    <link rel="stylesheet" type="text/css" href="../Content/MealBuilder.css?v=3" />
</asp:Content>

<asp:Content ID="MealBuilderContent" ContentPlaceHolderID="MainContent" runat="server">
    <%-- Partial-page updates: adding or changing ingredients refreshes the panels without reloading the page. --%>
    <asp:ScriptManager ID="smMealBuilder" runat="server" />
    <section class="app-page meal-builder-page">
        <div class="meal-builder-heading">
            <div>
                <p class="public-eyebrow">Virtual meal builder</p>
                <h1>Build your meal</h1>
                <p>Start with a base, add your main ingredients, then finish with toppings and sides. Drag ingredients onto the board or use the add button.</p>
            </div>
            <asp:HyperLink ID="hlSavedPlans" runat="server" NavigateUrl="~/Students/MyMealPlans.aspx" CssClass="meal-builder-plans-link">My saved plans</asp:HyperLink>
        </div>

        <asp:UpdatePanel ID="upMealBuilder" runat="server">
            <ContentTemplate>
                <asp:Label ID="lblMessage" runat="server" role="status" aria-live="polite" CssClass="meal-builder-message" EnableViewState="false" />

                <div class="meal-builder-grid">
                    <section class="meal-panel ingredient-panel" aria-labelledby="ingredient-heading">
                        <div class="meal-panel-heading">
                            <div>
                                <p class="meal-step">Step 1</p>
                                <h2 id="ingredient-heading">Choose ingredients</h2>
                            </div>
                            <span class="ingredient-result-count" id="ingredientResultCount" aria-live="polite"></span>
                        </div>

                        <div class="ingredient-filters">
                            <div class="meal-field meal-search-field">
                                <label for="ingredientSearch">Search ingredients</label>
                                <span class="meal-search-box">
                                    <span aria-hidden="true">&#128269;</span>
                                    <input type="search" id="ingredientSearch" placeholder="Try avocado" autocomplete="off" />
                                </span>
                            </div>
                        </div>

                        <div class="ingredient-list" id="ingredientList">
                            <asp:Repeater ID="rptSections" runat="server">
                                <ItemTemplate>
                                    <section class='ingredient-section<%# (bool)Eval("Locked") ? " is-locked" : "" %>'
                                        aria-labelledby='<%# "ingredient-section-" + Eval("Number") %>'>
                                        <div class="ingredient-section-heading">
                                            <span class="ingredient-section-number" aria-hidden="true"><%# Eval("Number") %></span>
                                            <div>
                                                <h3 id='<%# "ingredient-section-" + Eval("Number") %>'><%#: Eval("Title") %></h3>
                                                <p><%#: Eval("Hint") %></p>
                                            </div>
                                            <span class="ingredient-section-count"><%# Eval("Count") %></span>
                                        </div>
                                        <asp:PlaceHolder runat="server" Visible='<%# (bool)Eval("Locked") %>'>
                                            <p class="ingredient-section-lock"><span aria-hidden="true">&#128274;</span> Pick a base first to unlock this step.</p>
                                        </asp:PlaceHolder>
                                        <asp:PlaceHolder runat="server" Visible='<%# (int)Eval("Count") == 0 %>'>
                                            <p class="ingredient-empty">No ingredients are in this step yet.</p>
                                        </asp:PlaceHolder>
                                        <div class="ingredient-section-cards">
                                            <asp:Repeater ID="rptFoods" runat="server" DataSource='<%# Eval("Foods") %>'>
                                                <ItemTemplate>
                                                    <details class="ingredient-card<%# GetCardCssClass(Eval("FoodItemID"), Eval("BuilderSection")) %>"
                                                        draggable='<%# CanAdd(Eval("FoodItemID"), Eval("BuilderSection")) ? "true" : "false" %>'
                                                        data-food-id="<%# Eval("FoodItemID") %>"
                                                        data-search="<%#: Eval("FoodName") %> <%#: Eval("CategoryName") %>">
                                                        <summary>
                                                            <span class="ingredient-image-wrap">
                                                                <img src="<%# ResolveUrl(GetFoodImage(Convert.ToString(Eval("FoodName")))) %>"
                                                                    alt="" loading="lazy" width="64" height="64" />
                                                            </span>
                                                            <span class="ingredient-title">
                                                                <strong><%#: Eval("FoodName") %></strong>
                                                                <small><%#: Eval("ServingDescription") %> serving</small>
                                                                <%# GetServedInTag(Eval("BuilderSection"), Eval("ServedIn")) %>
                                                            </span>
                                                            <span class="ingredient-chevron" aria-hidden="true"></span>
                                                        </summary>
                                                        <div class="ingredient-details">
                                                            <p><span><%# Eval("Calories", "{0:0.##}") %></span> kcal</p>
                                                            <p><span><%# Eval("ProteinGrams", "{0:0.##}") %> g</span> protein</p>
                                                            <p><span><%# Eval("CarbsGrams", "{0:0.##}") %> g</span> carbs</p>
                                                            <p><span><%# Eval("FatGrams", "{0:0.##}") %> g</span> fat</p>
                                                            <asp:LinkButton ID="btnAddIngredient" runat="server" CssClass="ingredient-add"
                                                                CommandArgument='<%# Eval("FoodItemID") %>' OnCommand="AddFood_Command"
                                                                Enabled='<%# CanAdd(Eval("FoodItemID"), Eval("BuilderSection")) %>'
                                                                aria-label='<%# GetAddButtonText(Eval("FoodItemID"), Eval("BuilderSection")) + ": " + Eval("FoodName") %>'>
                                                                <%# GetAddButtonText(Eval("FoodItemID"), Eval("BuilderSection")) %> <span aria-hidden="true"></span>
                                                            </asp:LinkButton>
                                                        </div>
                                                    </details>
                                                </ItemTemplate>
                                            </asp:Repeater>
                                        </div>
                                    </section>
                                </ItemTemplate>
                            </asp:Repeater>
                            <asp:Panel ID="pnlNoFoods" runat="server" CssClass="ingredient-empty" Visible="false">
                                No ingredients are available yet.
                            </asp:Panel>
                            <p class="ingredient-empty" id="ingredientSearchEmpty" hidden>No ingredients match that search.</p>
                        </div>
                        <p class="ingredient-drag-tip"><span aria-hidden="true">&#8599;</span> Drag an ingredient onto the board, or open its card to add it.</p>
                    </section>

                    <section class="meal-panel bowl-panel" aria-labelledby="bowl-heading">
                        <div class="meal-panel-heading bowl-panel-heading">
                            <div>
                                <p class="meal-step">Step 2</p>
                                <h2 id="bowl-heading">Build your meal</h2>
                            </div>
                            <span class="bowl-item-badge"><asp:Label ID="lblIngredientCount" runat="server" /></span>
                        </div>

                        <div class="bowl-drop-zone" id="mealDropZone" aria-label="Drop ingredients here">
                            <div class="bowl-drop-prompt" aria-hidden="true">
                                <span></span>
                                Drop ingredient
                            </div>
                            <asp:Image ID="imgBowl" runat="server" CssClass="meal-bowl-image" />
                            <p class="bowl-caption"><asp:Label ID="lblBowlCaption" runat="server" /></p>
                        </div>

                        <div class="bowl-ingredients" aria-labelledby="bowl-ingredients-heading">
                            <div class="bowl-ingredients-heading">
                                <h3 id="bowl-ingredients-heading">In your meal</h3>
                                <span><asp:Label ID="lblServingCount" runat="server" /></span>
                            </div>
                            <asp:Panel ID="pnlEmptyPlate" runat="server" CssClass="empty-bowl-message">
                                <span aria-hidden="true">&#8592;</span>
                                <p>Your meal is empty. Pick a base from step 1 to start.</p>
                            </asp:Panel>
                            <asp:Repeater ID="rptPlate" runat="server" OnItemCommand="rptPlate_ItemCommand">
                                <ItemTemplate>
                                    <article class='bowl-ingredient-row<%# (bool)Eval("IsBase") ? " is-base" : "" %>'>
                                        <span class="bowl-ingredient-image">
                                            <img src="<%# ResolveUrl(GetFoodImage(Convert.ToString(Eval("FoodName")))) %>" alt="" width="42" height="42" />
                                        </span>
                                        <span class="bowl-ingredient-name">
                                            <strong><%#: Eval("FoodName") %></strong>
                                            <small><asp:PlaceHolder runat="server" Visible='<%# (bool)Eval("IsBase") %>'><em class="bowl-ingredient-base">Base</em> </asp:PlaceHolder><%#: Eval("ServingDescription") %></small>
                                        </span>
                                        <span class="serving-stepper" aria-label='<%#: "Servings of " + Eval("FoodName") %>'>
                                            <asp:LinkButton ID="btnDecrease" runat="server" CommandName="decrease"
                                                CommandArgument='<%# Eval("FoodItemID") %>' aria-label="Decrease serving">&minus;</asp:LinkButton>
                                            <span><%# Eval("Servings", "{0:0.##}") %></span>
                                            <asp:LinkButton ID="btnIncrease" runat="server" CommandName="increase"
                                                CommandArgument='<%# Eval("FoodItemID") %>' aria-label="Increase serving">+</asp:LinkButton>
                                        </span>
                                        <asp:LinkButton ID="btnRemove" runat="server" CssClass="ingredient-remove"
                                            CommandName="remove" CommandArgument='<%# Eval("FoodItemID") %>'
                                            aria-label='<%# "Remove " + Eval("FoodName") + " from meal" %>'>&times;</asp:LinkButton>
                                    </article>
                                </ItemTemplate>
                            </asp:Repeater>
                        </div>
                    </section>

                    <aside class="meal-panel nutrition-panel" aria-labelledby="nutrition-heading">
                        <div class="meal-panel-heading">
                            <div>
                                <p class="meal-step">Step 3</p>
                                <h2 id="nutrition-heading">Meal summary</h2>
                            </div>
                        </div>

                        <div class="calorie-total">
                            <span><asp:Label ID="lblCalories" runat="server" /></span>
                            <p>total calories</p>
                        </div>

                        <div class="macro-list">
                            <div class="macro-row macro-protein">
                                <div><span class="macro-dot"></span><strong>Protein</strong></div>
                                <span><asp:Label ID="lblProtein" runat="server" /> g</span>
                            </div>
                            <div class="macro-progress">
                                <span id="barProtein" runat="server" class="macro-progress-fill" role="progressbar" aria-label="Protein daily value"></span>
                            </div>
                            <p><asp:Label ID="lblProteinPercent" runat="server" /> of daily value</p>

                            <div class="macro-row macro-carbs">
                                <div><span class="macro-dot"></span><strong>Carbohydrates</strong></div>
                                <span><asp:Label ID="lblCarbs" runat="server" /> g</span>
                            </div>
                            <div class="macro-progress">
                                <span id="barCarbs" runat="server" class="macro-progress-fill" role="progressbar" aria-label="Carbohydrates daily value"></span>
                            </div>
                            <p><asp:Label ID="lblCarbsPercent" runat="server" /> of daily value</p>

                            <div class="macro-row macro-fat">
                                <div><span class="macro-dot"></span><strong>Total fat</strong></div>
                                <span><asp:Label ID="lblFat" runat="server" /> g</span>
                            </div>
                            <div class="macro-progress">
                                <span id="barFat" runat="server" class="macro-progress-fill" role="progressbar" aria-label="Fat daily value"></span>
                            </div>
                            <p><asp:Label ID="lblFatPercent" runat="server" /> of daily value</p>
                        </div>

                        <div class="daily-value-note">
                            <strong>Daily value guide</strong>
                            <p><asp:Label ID="lblDailyValues" runat="server" /></p>
                            <p>Based on general label references for a 2,000 kcal diet, not a personal target.</p>
                            <a href="https://www.fda.gov/food/nutrition-facts-label/daily-value-nutrition-and-supplement-facts-labels" target="_blank" rel="noopener">About daily values</a>
                        </div>

                        <div class="save-meal-card">
                            <h3>Save this meal</h3>
                            <asp:Label runat="server" AssociatedControlID="txtPlanName" Text="Meal name" />
                            <asp:TextBox ID="txtPlanName" runat="server" MaxLength="150" placeholder="e.g. Post-workout lunch" />
                            <asp:Button ID="btnSave" runat="server" Text="Save meal plan" OnClick="btnSave_Click" />
                        </div>

                        <p class="meal-art-credit">Ingredient artwork from <a href="https://github.com/jdecked/twemoji" target="_blank" rel="noopener">Twemoji</a>, licensed under CC BY 4.0.</p>
                    </aside>
                </div>
            </ContentTemplate>
        </asp:UpdatePanel>
    </section>
    <script src="../Scripts/MealBuilder.js?v=2"></script>
</asp:Content>
