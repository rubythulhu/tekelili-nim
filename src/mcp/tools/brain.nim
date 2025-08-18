##[
  Brain Tools - CRUD+Search Template System
  
  Provides template-based CRUD+search tool generation for all brain-backed collections.
  Each collection gets: create, read, update, delete, list, search tools automatically.
]##

import asyncdispatch, json, strutils, options, sequtils
import ia

##[
  Template for generating CRUD+search tools for any brain collection type.
  
  Generates 6 tools for each type:
  - create_[type]: Create new item
  - get_[type]: Get by ID
  - update_[type]: Update existing item  
  - delete_[type]: Delete/archive item
  - list_[type]s: List all with optional filters
  - search_[type]s: Full-text search
]##
template defineCrudSearchTools*(sv: McpServer, typeName: static[string],
                               CreateParamsType: typedesc, 
                               UpdateParamsType: typedesc,
                               GetParamsType: typedesc,
                               DeleteParamsType: typedesc, 
                               ListParamsType: typedesc,
                               SearchParamsType: typedesc,
                               ItemType: typedesc,
                               ListResponseType: typedesc,
                               SearchResponseType: typedesc,
                               createImpl, getImpl, updateImpl, deleteImpl, 
                               listImpl, searchImpl: untyped) =
  
  # CREATE tool
  sv.tool "create_" & typeName, "Create new " & typeName:
    proc(ctx: Context, params: CreateParamsType): ItemType =
      createImpl(params)
  
  # GET tool  
  sv.tool "get_" & typeName, "Get " & typeName & " by ID":
    proc(ctx: Context, params: GetParamsType): ItemType =
      getImpl(params)
  
  # UPDATE tool
  sv.tool "update_" & typeName, "Update existing " & typeName:
    proc(ctx: Context, params: UpdateParamsType): ItemType =
      updateImpl(params)
      
  # DELETE tool
  sv.tool "delete_" & typeName, "Delete " & typeName:
    proc(ctx: Context, params: DeleteParamsType): bool =
      deleteImpl(params)
      
  # LIST tool
  sv.tool "list_" & typeName & "s", "List all " & typeName & "s":
    proc(ctx: Context, params: ListParamsType): ListResponseType =
      listImpl(params)
      
  # SEARCH tool
  sv.tool "search_" & typeName & "s", "Search " & typeName & "s":
    proc(ctx: Context, params: SearchParamsType): SearchResponseType =
      searchImpl(params)