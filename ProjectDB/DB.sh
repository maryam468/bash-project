#!/bin/bash

DB_ROOT="./DB"
mkdir -p "$DB_ROOT"

function tables_menu {
    local dbname=$1
    local dbpath="$DB_ROOT/$dbname"

    while true; do
        echo "======= Tables Menu for '$dbname' ======="
        echo "1) Create Table"
        echo "2) List Tables"
        echo "3) Drop Table"
        echo "4) Insert into Table"
        echo "5) Select from Table"
        echo "6) Delete from Table"
        echo "7) Update Table"
        echo "8) Back to Main Menu"
        read -p "Enter choice: " tchoice

        case $tchoice in
            1)
                read -p "Enter new table name: " tablename
                if [ -z "$tablename" ]; then
                    echo "Table name cannot be empty"
                elif [ -f "$dbpath/$tablename" ]; then
                    echo "Table already exists"
                else
                    read -p "Enter columns (format: id:int,name:string,...): " cols
                    if [[ ! "$cols" =~ ^([^:]+:(int|string)(,[^:]+:(int|string))*)$ ]]; then
                        echo "Invalid columns format"
                    else
                        echo "$cols" > "$dbpath/$tablename"
                        echo "Table '$tablename' created successfully"
                    fi
                fi
                ;;
            2)
                echo "Tables in '$dbname':"
                ls "$dbpath"
                ;;
            3)
                read -p "Enter table name to drop: " tablename
                if [ -f "$dbpath/$tablename" ]; then
                    rm "$dbpath/$tablename"
                    echo "Table '$tablename' dropped successfully"
                else
                    echo "Table not found"
                fi
                ;;
            4)
                read -p "Enter table name to insert into: " tablename
                if [ ! -f "$dbpath/$tablename" ]; then
                    echo "Table not found"
                else
                    header=$(head -1 "$dbpath/$tablename")
                    IFS=',' read -ra cols <<< "$header"
                    row=""
                    id_exists=false

                    for col in "${cols[@]}"; do
                        cname=$(echo $col | cut -d: -f1)
                        ctype=$(echo $col | cut -d: -f2)
                        read -p "Enter value for $cname ($ctype): " val

                        if [ -z "$val" ]; then
                            echo "Value cannot be empty"
                            continue 2
                        fi

                        if [ "$ctype" == "int" ]; then
                            if ! [[ "$val" =~ ^[0-9]+$ ]]; then
                                echo "Invalid int value for $cname"
                                continue 2
                            fi
                        fi

                        if [ "$cname" == "id" ]; then
                            if grep -q "^$val," "$dbpath/$tablename"; then
                                echo "Error: ID already exists"
                                id_exists=true
                                break
                            fi
                        fi

                        row="$row$val,"
                    done

                    if $id_exists; then
                        continue
                    fi

                    echo "${row%,}" >> "$dbpath/$tablename"
                    echo "Row inserted successfully"
                fi
                ;;
            5)
                read -p "Enter table name to select from: " tablename
                if [ ! -f "$dbpath/$tablename" ]; then
                    echo "Table not found"
                elif [ $(wc -l < "$dbpath/$tablename") -le 1 ]; then
                    echo "No data in table"
                else
                    read -p "Enter id to search: " sid
                    if [ -z "$sid" ]; then
                        echo "ID required"
                    else
                        header=$(head -1 "$dbpath/$tablename")
                        row=$(grep "^$sid," "$dbpath/$tablename")
                        if [ -z "$row" ]; then
                            echo "ID not found"
                        else
                            echo "$header" | column -t -s","
                            echo "$row" | column -t -s","
                        fi
                    fi
                fi
                ;;
            6)
                read -p "Enter table name to delete from: " tablename
                if [ ! -f "$dbpath/$tablename" ]; then
                    echo "Table not found"
                elif [ $(wc -l < "$dbpath/$tablename") -le 1 ]; then
                    echo "No data to delete"
                else
                    column -t -s"," "$dbpath/$tablename"
                    read -p "Enter id of row to delete: " did
                    if [ -z "$did" ]; then
                        echo "ID required"
                    else
                        header=$(head -1 "$dbpath/$tablename")
                        echo "$header" > tmpfile
                        tail -n +2 "$dbpath/$tablename" | grep -v "^$did," >> tmpfile
                        mv tmpfile "$dbpath/$tablename"
                        echo "Row with id=$did deleted (if it existed)"
                    fi
                fi
                ;;
            7)
                read -p "Enter table name to update: " tablename
                if [ ! -f "$dbpath/$tablename" ]; then
                    echo "Table not found"
                elif [ $(wc -l < "$dbpath/$tablename") -le 1 ]; then
                    echo "No data to update"
                else
                    column -t -s"," "$dbpath/$tablename"
                    read -p "Enter id of row to update: " uid
                    if [ -z "$uid" ]; then
                        echo "ID required"
                    elif ! grep -q "^$uid," "$dbpath/$tablename"; then
                        echo "ID not found"
                    else
                        header=$(head -1 "$dbpath/$tablename")
                        IFS=',' read -ra cols <<< "$header"
                        row=$(grep "^$uid," "$dbpath/$tablename")
                        IFS=',' read -ra values <<< "$row"

                        echo "$header" > tmpfile
                        tail -n +2 "$dbpath/$tablename" | grep -v "^$uid," >> tmpfile

                        for i in "${!cols[@]}"; do
                            cname=$(echo "${cols[i]}" | cut -d: -f1)
                            ctype=$(echo "${cols[i]}" | cut -d: -f2)
                            echo "Current value of $cname: ${values[i]}"
                            read -p "Do you want to update $cname? (y/n/exit): " ans
                            if [[ "$ans" == "exit" ]]; then
                                break
                            elif [[ "$ans" == "y" ]]; then
                                while true; do
                                    read -p "Enter new value for $cname ($ctype): " val
                                    if [ -z "$val" ]; then
                                        echo "Value cannot be empty"
                                    elif [[ "$ctype" == "int" && ! "$val" =~ ^[0-9]+$ ]]; then
                                        echo "Invalid int value"
                                    elif [[ "$cname" == "id" && "$val" != "$uid" && $(grep -c "^$val," "$dbpath/$tablename") -gt 0 ]]; then
                                        echo "Error: This ID already exists"
                                    else
                                        values[i]="$val"
                                        break
                                    fi
                                done
                            fi
                        done
                        echo "${values[*]}" | sed 's/ /,/g' >> tmpfile
                        mv tmpfile "$dbpath/$tablename"
                        echo "Update completed"
                    fi
                fi
                ;;
            8)
                break
                ;;
            *)
                echo "Invalid choice"
                ;;
        esac
        echo ""
    done
}

function main_menu {
    while true; do
        echo "======= Database Management ======="
        echo "1) Create Database"
        echo "2) List Databases"
        echo "3) Connect to Database"
        echo "4) Drop Database"
        echo "5) Exit"
        read -p "Enter choice: " choice

        case $choice in
            1)
                read -p "Enter new database name: " dbname
                if [ -z "$dbname" ]; then
                    echo "Database name cannot be empty"
                elif [ -d "$DB_ROOT/$dbname" ]; then
                    echo "Database already exists"
                else
                    mkdir "$DB_ROOT/$dbname"
                    echo "Database '$dbname' created"
                fi
                ;;
            2)
                echo "Databases:"
                ls "$DB_ROOT"
                ;;
            3)
                read -p "Enter database name to connect: " dbname
                if [ -d "$DB_ROOT/$dbname" ]; then
                    echo "Connected to '$dbname'"
                    tables_menu "$dbname"
                else
                    echo "Database not found"
                fi
                ;;
            4)
                read -p "Enter database name to drop: " dbname
                if [ -d "$DB_ROOT/$dbname" ]; then
                    rm -r "$DB_ROOT/$dbname"
                    echo "Database '$dbname' dropped"
                else
                    echo "Database not found"
                fi
                ;;
            5)
                echo "Goodbye!"
                exit 0
                ;;
            *)
                echo "Invalid choice"
                ;;
        esac
        echo ""
    done
}

main_menu

