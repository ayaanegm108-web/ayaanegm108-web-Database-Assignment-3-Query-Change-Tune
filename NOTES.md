Task 3.3: What happens to the number
the number token will be cancelled and no body will take it
For example if that number was 5 and the transaction was cancelled so 5 will be lost and the next one will be 6
Test: the number taken inside the transaction = 84991, after the cancel (rollback) the next number = 84992
Task 5.22: Is the colleague's query correct?
Not correct => no guarantee that every time you execute it the same rows will appear => gonna differ
Solution => use ORDER BY => same result always
Task 6: Reading the Plan
Expected plan:
clustered index scan => Invoices
clustered index scan => StudentProfiles => sort
nested loop => join
hash match
Top
select
Where the guess was wrong, the explanation of every operator and every property: no notes yet
Task 7: Make It Faster

7.1

The problem => YEAR و MONTH => لازم تعمل العمليه دي علي كل الصفوف الاول وبعدا كدا تبدأ تختبر الشرط
Before: CPU time = 0 ms, elapsed time = 66 ms
After: CPU time = 0 ms, elapsed time = 0 ms

7.2

نفس مشكله اللي قبلها انه لازم انفذه للداتا كلها
Before: CPU time = 15 ms, elapsed time = 62 ms
After (way 1): CPU time = 15 ms, elapsed time = 62 ms
After (way 2): CPU time = 0 ms, elapsed time = 1 ms

7.3 (last names starting with "Abd")

Before: CPU time = 16 ms, elapsed time = 45 ms
After: CPU time = 16 ms, elapsed time = 14 ms

7.4

NO need! => solve the equation => Id = 50000

7.5

varchar => so no need for N before the ''
no data and here we go again

7.6

don't panic => no data
no need for that cause by default there is no case sensitivity

7.7

search screen: NULL when the box is empty
After: OPTION (RECOMPILE) => بيعمل execution plan جديده

7.8

Before: CONVERT(CHAR(10), PaidAtUtc, 120) => هتنفذ العمليه قبل ما تختبر الشرط. CPU time = 15 ms, elapsed time = 69 ms
After: CPU time = 0 ms, elapsed time = 42 ms
