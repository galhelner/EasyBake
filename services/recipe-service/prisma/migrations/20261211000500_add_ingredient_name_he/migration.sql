-- AlterTable
ALTER TABLE "Ingredient" ALTER COLUMN "name" DROP NOT NULL;
ALTER TABLE "Ingredient" ADD COLUMN "nameHe" TEXT;

-- CreateIndex
CREATE UNIQUE INDEX "Ingredient_nameHe_key" ON "Ingredient"("nameHe");

-- AddCheckConstraint
ALTER TABLE "Ingredient" ADD CONSTRAINT "Ingredient_name_or_nameHe_check" CHECK ("name" IS NOT NULL OR "nameHe" IS NOT NULL);
