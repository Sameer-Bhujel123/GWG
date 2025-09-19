codeunit 50103 "EBT Work Order Posting"
{
    Permissions = tabledata "EBT Posted Work Header" = imd,
                  tabledata "EBT Posted Work Line" = imd,
                  TableData "Item Entry Relation" = ri,
                  TableData "Value Entry Relation" = rid;

    TableNo = "EBT Work Header";

    trigger OnRun()
    var
        WorkHeader: Record "EBT Work Header";
    begin
        if not rec.Find() then
            Error(DocumentErrorsMgt.GetNothingToPostErrorMsg());
        WorkHeader.Copy(Rec);
        Code(WorkHeader);
        Rec := WorkHeader;
    end;

    local procedure Code(WorkHeader: Record "EBT Work Header")
    var
        ConfirmManagement: Codeunit "Confirm Management";
        WhseJnlRegisterLine: Codeunit "Whse. Jnl.-Register Line";
        ItemJnlPostLine: Codeunit "Item Jnl.-Post Line";
        EverythingPosted: Boolean;
    begin
        if not HideDialog then
            if not ConfirmManagement.GetResponseOrDefault(StrSubstNo(PostConfirmQst, WorkHeader."No."), true) then
                exit;
        if not HideDialog then begin
            Window.Open(
              '#1#################################\\' +
              Text007Lbl + '\\' +
              StrSubstNo(Text008Lbl, WorkHeader.TableCaption));
            Window.Update(1, WorkHeader."No.");

            InitPost(WorkHeader);
            Post(WorkHeader, ItemJnlPostLine, WhseJnlRegisterLine, EverythingPosted);
            FinalizePost(WorkHeader);
            Window.Close();
        end;
    end;

    local procedure InitPost(var WorkHeader: record "EBT Work Header")
    var
        SourceCodeSetup: Record "Source Code Setup";
        GenJnlCheckLine: Codeunit "Gen. Jnl.-Check Line";
        WorkLine: Record "EBT Work Lines";
    begin
        WorkHeader.TestField("Posting Date");
        PostingDate := WorkHeader."Posting Date";
        if GenJnlCheckLine.DateNotAllowed(WorkHeader."Posting Date") then
            WorkHeader.FieldError("Posting Date", Text001Lbl);
        WorkHeader.TestField("Item No.");
        if not IsOrderPostable(WorkHeader) then
            Error(DocumentErrorsMgt.GetNothingToPostErrorMsg());

        WorkLine.Reset();
        WorkLine.SetRange("Document No.", WorkHeader."No.");
        WorkLine.CalcSums("Unit Cost");

        GetPostingNo();
        SourceCodeSetup.Get();
        SourceCode := SourceCodeSetup."EBT Work Order";
    end;

    local procedure Post(var WorkHeader: Record "EBT Work Header"; var ItemJnlPostLine: Codeunit "Item Jnl.-Post Line"; var WhseJnlRegisterLine: Codeunit "Whse. Jnl.-Register Line"; var EverythingPosted: Boolean)
    var
        WorkLine: record "EBT Work Lines";
        PostedWorkHeader: Record "EBT Posted Work Header";
    begin
        WorkLine.LockTable();
        WorkHeader.LockTable();

        // Insert posted assembly header
        PostedWorkHeader.Init();
        PostedWorkHeader.TransferFields(WorkHeader);

        PostedWorkHeader."No." := PostingNo;
        PostedWorkHeader."Work No." := WorkHeader."No.";
        PostedWorkHeader."User ID" := CopyStr(UserId(), 1, MaxStrLen(PostedWorkHeader."User ID"));
        PostedWorkHeader.Insert();

        EverythingPosted := true;
        PostLines(WorkHeader, WorkLine, PostedWorkHeader, ItemJnlPostLine, WhseJnlRegisterLine, EverythingPosted);
        PostHeader(WorkHeader, PostedWorkHeader, ItemJnlPostLine, WhseJnlRegisterLine);
    end;

    local procedure PostLines(WorkHeader: Record "EBT Work Header"; var WorkLine: record "EBT Work Lines"; PostedWorkHeader: Record "EBT Posted Work Header"; var ItemJnlPostLine: Codeunit "Item Jnl.-Post Line"; var WhseJnlRegisterLine: Codeunit "Whse. Jnl.-Register Line"; var EverythingPosted: Boolean)
    var
        PostedWorkLine: Record "EBT Posted Work Line";
        LineCounter: Integer;
        ItemLedgEntryNo: Integer;
        QtyToOutput: Decimal;
    begin
        WorkLine.Reset();
        WorkLine.SetRange("Document No.", WorkHeader."No.");
        WorkLine.SetFilter("Item No.", '<>%1', '');

        LineCounter := 0;
        if WorkLine.FindSet() then
            repeat
                LineCounter := LineCounter + 1;
                if GuiAllowed then
                    Window.Update(2, LineCounter);
                GetLineQtys(QtyToOutput, WorkLine);
                ItemLedgEntryNo := 0;

                // Post Consumption
                if WorkLine.Quantity <> 0 then
                    ItemLedgEntryNo := PostItemConsumption(WorkHeader, WorkLine, ItemJnlPostLine, WhseJnlRegisterLine, PostingNo, QtyToOutput);


                // Insert posted Work lines
                PostedWorkLine.Init();
                PostedWorkLine.TransferFields(WorkLine);
                PostedWorkLine."Document No." := PostedWorkHeader."No.";
                PostedWorkLine.Quantity := QtyToOutput;
                PostedWorkLine."Work No." := WorkLine."Document No.";
                PostedWorkLine."Work Line No." := WorkLine."Line No.";
                //InsertLineItemEntryRelation(PostedWorkLine, ItemJnlPostLine, ItemLedgEntryNo);
                PostedWorkLine.Insert();
            until WorkLine.Next() = 0;
    end;

    local procedure PostHeader(var WorkHeader: Record "EBT Work Header"; var PostedWorkHeader: Record "EBT Posted Work Header"; var ItemJnlPostLine: Codeunit "Item Jnl.-Post Line"; var WhseJnlRegisterLine: Codeunit "Whse. Jnl.-Register Line")
    var
        ItemLedgEntryNo: Integer;
        QtyOutput: Decimal;
    begin
        WorkHeader.CalcFields(Quantity);
        QtyOutput := WorkHeader.Quantity;

        ItemLedgEntryNo :=
          PostItemConsume(
            WorkHeader, ItemJnlPostLine, WhseJnlRegisterLine, PostingNo, QtyOutput);
        //WhseAssemblyRelease.Release(WorkHeader);


        PostedWorkHeader.Quantity := QtyOutput;
        //InsertHeaderItemEntryRelation(PostedWorkHeader, ItemJnlPostLine, ItemLedgEntryNo);
        PostedWorkHeader.Modify();
    end;

    local procedure InsertLineItemEntryRelation(var PostedWorkLine: Record "EBT Posted Work Line"; var ItemJnlPostLine: Codeunit "Item Jnl.-Post Line"; ItemLedgEntryNo: Integer)
    var
        ItemEntryRelation: Record "Item Entry Relation";
        TempItemEntryRelation: Record "Item Entry Relation" temporary;
    begin
        if ItemJnlPostLine.CollectItemEntryRelation(TempItemEntryRelation) then begin
            if TempItemEntryRelation.Find('-') then
                repeat
                    ItemEntryRelation := TempItemEntryRelation;
                    //ItemEntryRelation.TransferFieldsPostedWorkLine(PostedWorkLine);
                    ItemEntryRelation.Insert();
                until TempItemEntryRelation.Next() = 0;
        end else
            PostedWorkLine."Item Shpt. Entry No." := ItemLedgEntryNo;
    end;

    local procedure InsertHeaderItemEntryRelation(var PostedWorkHeader: Record "EBT Posted Work Header"; var ItemJnlPostLine: Codeunit "Item Jnl.-Post Line"; ItemLedgEntryNo: Integer)
    var
        ItemEntryRelation: Record "Item Entry Relation";
        TempItemEntryRelation: Record "Item Entry Relation" temporary;
    begin
        if ItemJnlPostLine.CollectItemEntryRelation(TempItemEntryRelation) then begin
            if TempItemEntryRelation.Find('-') then
                repeat
                    ItemEntryRelation := TempItemEntryRelation;
                    //ItemEntryRelation.TransferFieldsPostedWorkHeader(PostedWorkHeader);
                    ItemEntryRelation.Insert();
                until TempItemEntryRelation.Next() = 0;
        end else
            PostedWorkHeader."Item Rcpt. Entry No." := ItemLedgEntryNo;
    end;

    local procedure PostItemConsume(WorkHeader: Record "EBT Work Header"; var ItemJnlPostLine: Codeunit "Item Jnl.-Post Line"; var WhseJnlRegisterLine: Codeunit "Whse. Jnl.-Register Line"; DocumentNo: Code[20]; QtyToDisassemble: Decimal): Integer
    var
        Item: Record Item;
        ItemJnlLine: Record "Item Journal Line";
    begin
        Item.Get(WorkHeader."Item No.");
        ItemJnlLine.Init();
        ItemJnlLine."Entry Type" := ItemJnlLine."Entry Type"::"Positive Adjmt.";
        ItemJnlLine."Source Code" := SourceCode;
        ItemJnlLine."Document Type" := ItemJnlLine."Document Type"::"Posted Work Order";
        ItemJnlLine."Document No." := DocumentNo;
        ItemJnlLine."Document Date" := PostingDate;
        ItemJnlLine."Document Line No." := 0;
        ItemJnlLine."Order Type" := ItemJnlLine."Order Type"::"Word Order";
        ItemJnlLine."Order No." := WorkHeader."No.";
        ItemJnlLine."Order Line No." := 0;
        ItemJnlLine."Source Type" := ItemJnlLine."Source Type"::Item;
        ItemJnlLine."Source No." := WorkHeader."Item No.";
        ItemJnlLine."Shortcut Dimension 1 Code" := WorkHeader."Shortcut Dimension 1 Code";
        ItemJnlLine."Shortcut Dimension 2 Code" := WorkHeader."Shortcut Dimension 2 Code";
        ItemJnlLine."Dimension Set ID" := WorkHeader."Dimension Set ID";

        ItemJnlLine."Posting Date" := PostingDate;
        ItemJnlLine."Posting No. Series" := InventorySetup."EBT Pstd Work Order Nos.";
        ItemJnlLine.Type := ItemJnlLine.Type::" ";
        ItemJnlLine."Item No." := WorkHeader."Item No.";
        ItemJnlLine."Gen. Prod. Posting Group" := Item."Gen. Prod. Posting Group";
        ItemJnlLine."Inventory Posting Group" := Item."Inventory Posting Group";

        ItemJnlLine."Unit of Measure Code" := Item."Base Unit of Measure";
        ItemJnlLine."Qty. per Unit of Measure" := 1;
        ItemJnlLine."Qty. Rounding Precision" := WorkHeader."Qty. Rounding Precision";
        ItemJnlLine.Quantity := QtyToDisassemble;
        ItemJnlLine."Quantity (Base)" := QtyToDisassemble;
        ItemJnlLine."Variant Code" := WorkHeader."Variant Code";
        ItemJnlLine.Description := WorkHeader.Description;
        ItemJnlLine.Validate("Location Code", WorkHeader."Location Code");
        ItemJnlLine."Bin Code" := WorkHeader."Bin Code";
        ItemJnlLine."Item Category Code" := Item."Item Category Code";

        //WorkHeaderReserve.TransferDisasmHeaderToItemJnlLine(WorkHeader, ItemJnlLine, ItemJnlLine."Quantity (Base)", false);
        PostItemJnlLine(ItemJnlLine, ItemJnlPostLine);
        //WorkHeaderReserve.UpdateItemTrackingAfterPosting(WorkHeader);
        PostWhseJnlLine(WorkHeader, ItemJnlLine, ItemJnlPostLine, WhseJnlRegisterLine, 0);
        exit(ItemJnlLine."Item Shpt. Entry No.");
    end;

    local procedure PostItemConsumption(WorkHeader: Record "EBT Work Header"; WorkLine: Record "EBT Work Lines"; var ItemJnlPostLine: Codeunit "Item Jnl.-Post Line"; var WhseJnlRegisterLine: Codeunit "Whse. Jnl.-Register Line"; DocumentNo: Code[20]; QtyToOutput: Decimal): Integer
    var
        Item: Record Item;
        ItemJnlLine: Record "Item Journal Line";
    begin
        Item.Get(WorkLine."Item No.");
        ItemJnlLine.Init();
        ItemJnlLine."Entry Type" := ItemJnlLine."Entry Type"::"Negative Adjmt.";

        ItemJnlLine."Source Code" := SourceCode;
        ItemJnlLine."Document Type" := ItemJnlLine."Document Type"::"Posted Work Order";
        ItemJnlLine."Document No." := DocumentNo;
        ItemJnlLine."Document Date" := PostingDate;
        ItemJnlLine."Document Line No." := 0;
        ItemJnlLine."Order Type" := ItemJnlLine."Order Type"::"Word Order";
        ItemJnlLine."Order No." := WorkLine."Document No.";
        ItemJnlLine."Order Line No." := 0;
        ItemJnlLine."Source Type" := ItemJnlLine."Source Type"::Item;
        ItemJnlLine."Source No." := WorkLine."Item No.";
        ItemJnlLine."Shortcut Dimension 1 Code" := WorkHeader."Shortcut Dimension 1 Code";
        ItemJnlLine."Shortcut Dimension 2 Code" := WorkHeader."Shortcut Dimension 2 Code";
        ItemJnlLine."Dimension Set ID" := WorkHeader."Dimension Set ID";

        ItemJnlLine."Posting Date" := PostingDate;
        ItemJnlLine."Posting No. Series" := InventorySetup."EBT Pstd Work Order Nos.";
        ItemJnlLine.Type := ItemJnlLine.Type::" ";
        ItemJnlLine."Item No." := WorkLine."Item No.";
        ItemJnlLine."Gen. Prod. Posting Group" := Item."Gen. Prod. Posting Group";
        ItemJnlLine."Inventory Posting Group" := Item."Inventory Posting Group";

        ItemJnlLine."Unit of Measure Code" := Item."Base Unit of Measure";
        ItemJnlLine."Qty. per Unit of Measure" := 1;
        ItemJnlLine."Qty. Rounding Precision" := WorkLine."Qty. Rounding Precision";
        ItemJnlLine.Quantity := QtyToOutput;
        ItemJnlLine."Quantity (Base)" := QtyToOutput;
        ItemJnlLine."Variant Code" := WorkLine."Variant Code";
        ItemJnlLine.Description := WorkLine.Description;
        ItemJnlLine.Validate("Location Code", WorkLine."Location Code");
        ItemJnlLine."Bin Code" := WorkLine."Bin Code";
        ItemJnlLine."Unit Cost" := WorkLine."Unit Cost";
        ItemJnlLine."Item Category Code" := Item."Item Category Code";

        PostItemJnlLine(ItemJnlLine, ItemJnlPostLine);
        PostWhseJnlLine(WorkHeader, ItemJnlLine, ItemJnlPostLine, WhseJnlRegisterLine, 1);
        exit(ItemJnlLine."Item Shpt. Entry No.");
    end;

    local procedure PostItemJnlLine(var ItemJnlLine: Record "Item Journal Line"; var ItemJnlPostLine: Codeunit "Item Jnl.-Post Line")
    var
        OrigItemJnlLine: Record "Item Journal Line";
        ItemShptEntry: Integer;
    begin
        OrigItemJnlLine := ItemJnlLine;
        ItemJnlPostLine.RunWithCheck(ItemJnlLine);
        ItemShptEntry := ItemJnlLine."Item Shpt. Entry No.";
        ItemJnlLine := OrigItemJnlLine;
        ItemJnlLine."Item Shpt. Entry No." := ItemShptEntry;
    end;



    local procedure IsOrderPostable(WorkHeader: record "EBT Work Header"): Boolean
    var
        WorkLine: record "EBT Work Lines";
    begin
        WorkLine.SetRange("Document No.", WorkHeader."No.");
        if WorkLine.IsEmpty() then
            exit(false);

        WorkLine.SetFilter(Quantity, '<>0');
        exit(not WorkLine.IsEmpty);
    end;

    local procedure GetPostingNo()
    var
        NoSeries: Codeunit NoSeriesManagement;
    begin
        InventorySetup.Get();
        InventorySetup.TestField("EBT Pstd Work Order Nos.");
        PostingNo := NoSeries.GetNextNo(InventorySetup."EBT Pstd Work Order Nos.", Postingdate, true);
    end;

    local procedure FinalizePost(WorkHeader: Record "EBT Work Header")
    begin
        DeleteAssemblyDocument(WorkHeader);
    end;

    local procedure DeleteAssemblyDocument(WorkHeader: Record "EBT Work Header")
    begin

        WorkHeader.Delete(true);
    end;

    local procedure PostWhseJnlLine(WorkHeader: Record "EBT Work Header"; ItemJnlLine: Record "Item Journal Line"; var ItemJnlPostLine: Codeunit "Item Jnl.-Post Line"; var WhseJnlRegisterLine: Codeunit "Whse. Jnl.-Register Line"; SourceType: Option "Work Header","Work Line")
    var
        Location: Record Location;
        Item: Record Item;
        TempWhseJnlLine: Record "Warehouse Journal Line" temporary;
        TempWhseJnlLine2: Record "Warehouse Journal Line" temporary;
        TempTrackingSpecification: Record "Tracking Specification" temporary;
        ItemTrackingMgt: Codeunit "Item Tracking Management";
        IsHandled: Boolean;

    begin
        if Item.Get(ItemJnlLine."Item No.") then
            if Item.IsNonInventoriableType() then
                exit;

        GetLocation(ItemJnlLine."Location Code", Location);
        if not Location."Bin Mandatory" then
            exit;

        if not IsHandled then
            if ItemTrackingMgt.GetWhseItemTrkgSetup(ItemJnlLine."Item No.") then
                if ItemJnlPostLine.CollectTrackingSpecification(TempTrackingSpecification) then
                    if TempTrackingSpecification.FindSet() then
                        repeat
                            if SourceType = SourceType::"Work Header" then
                                TempTrackingSpecification."Source Type" := DATABASE::"EBT Work Header"
                            else
                                TempTrackingSpecification."Source Type" := Database::"EBT Work Lines";
                            TempTrackingSpecification."Source Subtype" := 1;
                            TempTrackingSpecification."Source ID" := WorkHeader."No.";
                            TempTrackingSpecification."Source Batch Name" := '';
                            TempTrackingSpecification."Source Prod. Order Line" := 0;
                            TempTrackingSpecification."Source Ref. No." := ItemJnlLine."Order Line No.";
                            TempTrackingSpecification.Modify();
                        until TempTrackingSpecification.Next() = 0;
        if SourceType = SourceType::"Work Header" then
            CreateWhseJnlLine(Location, TempWhseJnlLine, ItemJnlLine, 0)
        else
            CreateWhseJnlLine(Location, TempWhseJnlLine, ItemJnlLine, 1);
        ItemTrackingMgt.SplitWhseJnlLine(TempWhseJnlLine, TempWhseJnlLine2, TempTrackingSpecification, false);
        if TempWhseJnlLine2.FindSet() then
            repeat
                WhseJnlRegisterLine.Run(TempWhseJnlLine2);
            until TempWhseJnlLine2.Next() = 0;
    end;

    local procedure GetLocation(LocationCode: Code[10]; var Location: Record Location)
    begin
        if LocationCode = '' then
            Location.GetLocationSetup(LocationCode, Location)
        else
            if Location.Code <> LocationCode then
                Location.Get(LocationCode);
    end;

    local procedure CreateWhseJnlLine(Location: Record Location; var WhseJnlLine: Record "Warehouse Journal Line"; ItemJnlLine: Record "Item Journal Line"; SourceType: Option "Work Header","Work Line")
    var
        WMSManagement: Codeunit "WMS Management";
        WhseMgt: Codeunit "Whse. Management";
    begin
        if SourceType = SourceType::"Work Line" then
            WMSManagement.CheckAdjmtBin(Location, ItemJnlLine.Quantity, false)
        else
            WMSManagement.CheckAdjmtBin(Location, ItemJnlLine.Quantity, true);


        WMSManagement.CreateWhseJnlLine(ItemJnlLine, 0, WhseJnlLine, false);

        if SourceType = SourceType::"Work Line" then
            WhseJnlLine."Source Type" := DATABASE::"EBT Work Lines"
        else
            WhseJnlLine."Source Type" := Database::"EBT Work Header";

        WhseJnlLine."Source Subtype" := 1;
        WhseJnlLine."Source Code" := SourceCode;
        WhseJnlLine."Source Document" := WhseMgt.GetWhseJnlSourceDocument(WhseJnlLine."Source Type", WhseJnlLine."Source Subtype");
        WhseJnlLine."Source No." := ItemJnlLine."Order No.";
        WhseJnlLine."Source Line No." := ItemJnlLine."Order Line No.";
        WhseJnlLine."Reason Code" := ItemJnlLine."Reason Code";
        WhseJnlLine."Registering No. Series" := ItemJnlLine."Posting No. Series";
        //WhseJnlLine."Whse. Document Type" := WhseJnlLine."Whse. Document Type"::Work;
        WhseJnlLine."Whse. Document No." := ItemJnlLine."Order No.";
        WhseJnlLine."Whse. Document Line No." := ItemJnlLine."Order Line No.";
        //WhseJnlLine."Reference Document" := WhseJnlLine."Reference Document"::Work;
        WhseJnlLine."Reference No." := ItemJnlLine."Document No.";
        if Location."Directed Put-away and Pick" then
            WMSManagement.CalcCubageAndWeight(
              ItemJnlLine."Item No.", ItemJnlLine."Unit of Measure Code", WhseJnlLine."Qty. (Absolute)",
              WhseJnlLine.Cubage, WhseJnlLine.Weight);
        CheckWhseJnlLine(WhseJnlLine);
    end;

    local procedure CheckWhseJnlLine(var WhseJnlLine: Record "Warehouse Journal Line")
    var
        WMSManagement: Codeunit "WMS Management";
    begin
        WMSManagement.CheckWhseJnlLine(WhseJnlLine, 0, 0, false);
    end;

    local procedure GetLineQtys(var LineQty: Decimal; WorkLine: Record "EBT Work Lines")
    begin
        LineQty := RoundQuantity(WorkLine.Quantity, WorkLine."Qty. Rounding Precision");
    end;

    local procedure RoundQuantity(Qty: Decimal; QtyRoundingPrecision: Decimal): Decimal
    begin
        if QtyRoundingPrecision = 0 then
            QtyRoundingPrecision := UOMMgt.QtyRndPrecision();

        exit(Round(Qty, QtyRoundingPrecision))
    end;


    var
        UOMMgt: Codeunit "Unit of Measure Management";
        InventorySetup: Record "Inventory Setup";
        DocumentErrorsMgt: Codeunit "Document Errors Mgt.";
        Window: Dialog;
        PostingNo: Code[20];
        SourceCode: Code[10];
        PostingDate: Date;
        HideDialog: Boolean;
        PostConfirmQst: Label 'Do you want to post the Work Order %1?', Comment = '%1 = No.';
        Text001Lbl: Label 'is not within your range of allowed posting dates.', Comment = 'starts with "Posting Date"';
        Text007Lbl: Label 'Posting lines              #2######', Comment = '#2:Line Counter';
        Text008Lbl: Label 'Posting %1', Comment = '%1:Work Header No';
}
