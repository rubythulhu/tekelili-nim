import macros, ia

# Test the two different pragma syntaxes to see AST differences
macro debugPragmaSyntax(T: typedesc): untyped =
  let typeImpl = T.getTypeImpl()
  var actualTypeImpl = typeImpl
  if typeImpl.kind == nnkBracketExpr and $typeImpl[0] == "typeDesc":
    let actualTypeSym = typeImpl[1]
    actualTypeImpl = actualTypeSym.getImpl()
  
  echo "=== AST DEBUG FOR ", $T, " ==="
  if actualTypeImpl.kind == nnkTypeDef and actualTypeImpl.len > 2 and actualTypeImpl[2].kind == nnkObjectTy:
    let objectTy = actualTypeImpl[2]
    if objectTy.len > 2:
      let recList = objectTy[2]
      if recList.kind == nnkRecList:
        for node in recList:
          if node.kind == nnkIdentDefs:
            for fieldIdx in 0..<node.len-2:
              let fieldNode = node[fieldIdx]
              echo "Field node kind: ", fieldNode.kind
              if fieldNode.kind == nnkPragmaExpr:
                echo "  Field name: ", $fieldNode[0]
                echo "  Pragmas: ", fieldNode[1].repr
                let pragmas = fieldNode[1]
                if pragmas.kind == nnkPragma:
                  for pragma in pragmas:
                    echo "    Pragma kind: ", pragma.kind
                    echo "    Pragma repr: ", pragma.repr
  
  result = quote do:
    discard

type
  TestColonSyntax = object
    field1 {.iaDesc: "description with colon".}: string
  
  TestParenSyntax = object  
    field2 {.iaDesc("description with parens").}: string

debugPragmaSyntax(TestColonSyntax)
debugPragmaSyntax(TestParenSyntax)