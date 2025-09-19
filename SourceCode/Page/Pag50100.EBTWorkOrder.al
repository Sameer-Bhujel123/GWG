page 50100 "EBT Work Order"
{
    ApplicationArea = All;
    Caption = 'Work Order';
    PageType = Card;
    SourceTable = "EBT Work Header";
    UsageCategory = None;
    layout
    {
        area(content)
        {
            group(General)
            {
                Caption = 'General';

                field("No."; Rec."No.")
                {
                    ToolTip = 'Specifies the value of the Work Order No. field.';
                    AssistEdit = true;

                    trigger OnAssistEdit()
                    begin
                        if rec.AssistEdit(xRec) then
                            CurrPage.Update();
                    end;
                }
                field("Item No."; Rec."Item No.")
                {
                    ToolTip = 'Specifies the value of the Item No. field.';

                }
                field("Location Code"; Rec."Location Code")
                {
                    ToolTip = 'Specifies the value of the Location Code field.';
                }
                field("Bin Code"; Rec."Bin Code")
                {
                    ToolTip = 'Specifies the value of the Bin Code field.';
                }
                field(Quantity; Rec.Quantity)
                {
                    ToolTip = 'Specifies the value of the Quantity field.';
                    trigger OnValidate()
                    var
                        myInt: Integer;
                    begin
                        CurrPage.Update();
                    end;
                }

                field("Unit Of Measure"; Rec."Unit Of Measure Code")
                {
                    ToolTip = 'Specifies the value of the Unit Of Measure  field.';
                }
                field("Posting Date"; Rec."Posting Date")
                {
                    ToolTip = 'Specifies the value of the Posting Date  field.';
                }
                field("Unit Cost"; Rec."Unit Cost")
                {
                    ToolTip = 'Specifies the value of the Unit Cost field.';
                }
            }
            part("EBT Work Lines"; "EBT Work Order Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Document No." = field("No.");
                UpdatePropagation = Both;
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Dimensions)
            {
                AccessByPermission = TableData Dimension = R;
                ApplicationArea = Dimensions;
                Caption = 'Dimensions';
                Image = Dimensions;
                ShortCutKey = 'Alt+D';
                ToolTip = 'View or edit dimensions, such as area, project, or department, that you can assign to sales and purchase documents to distribute costs and analyze transaction history.';

                trigger OnAction()
                begin
                    Rec.ShowDimensions();
                end;
            }
            action("Posted Work Order")
            {
                Caption = 'Posted Work Order';
                Image = PostedOrder;
                ApplicationArea = All;
                ToolTip = 'Executes the Posted Work Order action.';
                RunObject = page "EBT Posted Work Orders";
                RunPageLink = "Work No." = field("No.");
            }
            action("&Posting")
            {
                Caption = 'Post';
                Image = Post;
                ApplicationArea = All;
                ToolTip = 'Executes the  action.';
                trigger OnAction()
                begin
                    PostWork(CODEUNIT::"EBT Work Order Posting", "Navigate After Posting"::"Posted Document");
                end;
            }
        }
        area(Promoted)
        {
            actionref(Posting; "&Posting")
            { }
        }
    }


    protected procedure PostWork(PostingCodeunitID: Integer; Navigate: Enum "Navigate After Posting")
    var
        WorkHeader: Record "EBT Work Header";
        PostedWorkHeader: Record "EBT Posted Work Header";
        DocumentIsPosted: Boolean;
        OpenPostedCfmLbl: Label 'Do you want to open the Posted Work Order?';
    begin
        WorkCheckAllLinesHaveQuantityAssigned();
        Rec.SendToPosting(PostingCodeunitID);
        DocumentIsPosted := (not WorkHeader.Get(Rec."No."));
        CurrPage.Update(false);

        case Navigate of
            "Navigate After Posting"::"Posted Document":
                if DocumentIsPosted then begin
                    PostedWorkHeader.SetRange("Work No.", rec."No.");
                    PostedWorkHeader.FindLast();
                    CurrPage.Close();
                    if not Confirm(OpenPostedCfmLbl, false) then
                        exit;
                    Page.Run(page::"EBT Posted Work Order", PostedWorkHeader);
                end;
            "Navigate After Posting"::"New Document":
                if DocumentIsPosted then begin
                    Clear(WorkHeader);
                    WorkHeader.Init();
                    WorkHeader.Insert(true);
                    PAGE.Run(PAGE::"EBT Work Order", WorkHeader);
                end;
        end;
    end;

    local procedure WorkCheckAllLinesHaveQuantityAssigned()
    var
        WorkLine: Record "EBT Work Lines";
        LinesMissingQuantityConfirmQst: Label 'One or more document lines with a value in the No. field do not have quantity specified. \Do you want to continue?';
    begin
        WorkLine.SetRange("Document No.", Rec."No.");
        WorkLine.SetFilter("Item No.", '<>%1', '');
        WorkLine.SetRange(Quantity, 0);
        if not WorkLine.IsEmpty() and GuiAllowed then
            if Confirm(LinesMissingQuantityConfirmQst, false) then
                exit
            else
                Error('');
    end;
}
