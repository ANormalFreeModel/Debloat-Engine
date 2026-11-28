unit avlnodepoolfix;

{$mode objfpc}{$H+}

interface

implementation

uses AVL_Tree;

type
  t_unpooled_avl_node_manager = class(TAVLTreeNodeMemManager)
  public
    function NewNode: TAVLTreeNode; override;
    procedure DisposeNode(ANode: TAVLTreeNode); override;
  end;

function t_unpooled_avl_node_manager.NewNode: TAVLTreeNode;
begin
  Result := TAVLTreeNode.Create;
end;

procedure t_unpooled_avl_node_manager.DisposeNode(ANode: TAVLTreeNode);
begin
  ANode.Free;
end;

initialization

  NodeMemManager := t_unpooled_avl_node_manager.Create;

end.
